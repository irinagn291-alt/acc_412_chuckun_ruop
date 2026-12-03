import Foundation
#if os(iOS)
import UIKit
#endif

/// In-memory source of truth. The archive file is a projection, saved 250ms after each mark.
@MainActor
final class ShuttleStore: ObservableObject {
    @Published var archive: ShuttleRootArchive
    @Published var bootMessage: String?
    @Published var mediaMessage: String?
    @Published var refusalMessage: String?
    @Published var isImporting = false
    @Published var pendingPhoto: String?
    @Published var pendingVoice: String?
    @Published var cover: HubCover?
    /// Review-only destination that is not the hub, the log sheet, or the year cover.
    @Published var board: String?
    @Published var footprint: Int64 = 0
    @Published private(set) var ready = false

    private let defaults: UserDefaults?
    private var saveTask: Task<Void, Never>?
    private var routed = false
    private let allowsDemoSeed: Bool

    init(defaults: UserDefaults = .standard, allowsDemoSeed: Bool = true) {
        self.defaults = defaults
        self.allowsDemoSeed = allowsDemoSeed
        archive = .empty()
    }

    #if DEBUG && targetEnvironment(simulator)
    init(reviewArchive: ShuttleRootArchive) {
        defaults = nil
        allowsDemoSeed = false
        archive = reviewArchive
        ready = true
    }

    func routeCaptureIfNeeded() {
        guard defaults == nil, !routed, let key = ReviewLaunch.captureKey else { return }
        routed = true
        openReviewCover(key)
    }
    #endif

    var todayKey: Int { DayKey.make(Date()) }

    var phase: ShedPhase { ShedFoldReducer.phase(marks: archive.marks, dayKey: todayKey) }

    var bare: Bool { ShedFoldReducer.isBare(marks: archive.marks) }

    var warpToday: Int { ShedFoldReducer.warpCount(marks: archive.marks, dayKey: todayKey) }

    var onThisDay: [ThreadMark] { OnThisDayMatcher.matches(marks: archive.marks, today: todayKey) }

    var cloth: [Int: Int] { ShedFoldReducer.clothDensity(marks: archive.marks) }

    /// Seated passes whose day key falls in the current calendar year.
    var yearFiled: Int {
        let year = DayKey.year(todayKey)
        return cloth.reduce(into: 0) { partial, pair in
            if DayKey.year(pair.key) == year { partial += pair.value }
        }
    }

    func boot() async {
        guard let defaults else { return }
        let defaultsData = defaults.data(forKey: ShuttleArchiveStore.defaultsKey)
        let demoAlready = defaults.bool(forKey: ShuttleArchiveStore.demoKey)
        let seedAllowed = allowsDemoSeed
        let outcome = await Task.detached { @Sendable () -> ShuttleBootPayload in
            shuttleRead(defaultsData: defaultsData, seedAllowed: seedAllowed, demoAlready: demoAlready)
        }.value
        if let written = outcome.defaultsData {
            defaults.set(written, forKey: ShuttleArchiveStore.defaultsKey)
        }
        if outcome.markDemo {
            defaults.set(true, forKey: ShuttleArchiveStore.demoKey)
        }
        archive = outcome.archive
        bootMessage = outcome.message
        rollMidnight()
        routeIfNeeded()
        ready = true
        await refreshFootprint()
    }

    func shed(caption: String) {
        let result = ShedFoldReducer.apply(
            .shed(caption: caption.trimmingCharacters(in: .whitespacesAndNewlines), dayKey: todayKey, at: Date()),
            marks: archive.marks
        )
        archive.marks = result.marks
        refusalMessage = result.refusal == .snarl
            ? String(localized: "This day is already open. Seat it on the timeline before you open another.")
            : nil
        if result.refusal == nil {
            pendingPhoto = nil
            pendingVoice = nil
        }
        commit(success: result.refusal == nil)
    }

    func pass() {
        let result = ShedFoldReducer.apply(
            .pass(dayKey: todayKey, at: Date(), photoFile: pendingPhoto, voiceFile: pendingVoice),
            marks: archive.marks
        )
        archive.marks = result.marks
        if result.refusal == .slack {
            refusalMessage = String(localized: "Today is closed. Write a line, then open the day.")
        } else {
            refusalMessage = nil
            pendingPhoto = nil
            pendingVoice = nil
        }
        commit(success: result.refusal == nil)
    }

    func peel() {
        let day = archive.marks.last(where: { $0.dayKey == todayKey && $0.kind == .pass })?.dayKey
            ?? archive.marks.last(where: { $0.kind == .pass })?.dayKey
            ?? todayKey
        let result = ShedFoldReducer.apply(.peel(dayKey: day, at: Date()), marks: archive.marks)
        archive.marks = result.marks
        refusalMessage = nil
        commit(success: false)
    }

    /// Writes a reflection onto the open line, or opens today when the day is still closed.
    func reviseOpenLine(_ caption: String) {
        let line = caption.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !line.isEmpty else { return }
        if let index = archive.marks.lastIndex(where: { $0.dayKey == todayKey && $0.kind == .shed }) {
            archive.marks[index].caption = line
            refusalMessage = nil
            commit(success: false)
        } else {
            shed(caption: line)
        }
    }

    func rollMidnight() {
        let result = ShedFoldReducer.apply(.driftIfNeeded(today: todayKey, at: Date()), marks: archive.marks)
        guard result.marks != archive.marks else { return }
        archive.marks = result.marks
        refusalMessage = String(localized: "Midnight closed an open day. That day stays unfinished. Write a line to open today.")
        commit(success: false)
    }

    func finishOnboarding() {
        archive.onboardingComplete = true
        commit(success: false)
        routeIfNeeded()
    }

    func replayOnboarding() {
        archive.onboardingComplete = false
        commit(success: false)
    }

    func setHaptics(_ enabled: Bool) {
        archive.hapticsEnabled = enabled
        commit(success: false)
    }

    func setVoicePlayback(_ enabled: Bool) {
        archive.voicePlaybackEnabled = enabled
        commit(success: false)
    }

    func resetAllData() async {
        saveTask?.cancel()
        archive = .empty()
        archive.onboardingComplete = true
        pendingPhoto = nil
        pendingVoice = nil
        refusalMessage = nil
        bootMessage = nil
        guard let defaults else {
            #if DEBUG && targetEnvironment(simulator)
            try? PassMediaStore.removeAll()
            #endif
            return
        }
        do {
            let blank = try ShuttleArchiveStore.encode(ShuttleRootArchive.empty())
            let kept = ShuttleRootArchive(
                schemaVersion: ShuttleRootArchive.currentSchema,
                marks: [],
                onboardingComplete: true,
                hapticsEnabled: true,
                voicePlaybackEnabled: true
            )
            let keptData = try ShuttleArchiveStore.encode(kept)
            try await Task.detached { @Sendable in
                let folder = try ShuttleArchiveStore.directory()
                try ShuttleArchiveStore.writeFile(blank, folder: folder)
                try PassMediaStore.removeAll()
                try ShuttleArchiveStore.writeFile(keptData, folder: folder)
            }.value
            defaults.set(keptData, forKey: ShuttleArchiveStore.defaultsKey)
            archive = kept
        } catch {
            bootMessage = String(localized: "The reset did not finish writing. Try again.")
        }
        await refreshFootprint()
    }

    func retryLoad() async {
        guard defaults != nil else { return }
        ready = false
        await boot()
    }

    func attachPhoto(_ data: Data) async {
        let started = Date()
        isImporting = false
        let spinner = Task { @MainActor in
            try? await Task.sleep(nanoseconds: 150_000_000)
            if !Task.isCancelled { self.isImporting = true }
        }
        do {
            let name = try await PassMediaStore.writeJPEG(data)
            pendingPhoto = name
            mediaMessage = nil
        } catch {
            mediaMessage = String(localized: "The photo did not save. Try another image.")
        }
        spinner.cancel()
        if Date().timeIntervalSince(started) < 0.15 {
            isImporting = false
        } else {
            isImporting = false
        }
    }

    func attachVoice(_ url: URL) async {
        do {
            let name = try await PassMediaStore.writeVoice(url)
            pendingVoice = name
            mediaMessage = nil
        } catch {
            mediaMessage = String(localized: "The voice note did not save. Record it again.")
        }
    }

    func clearPendingPhoto() { pendingPhoto = nil }
    func clearPendingVoice() { pendingVoice = nil }

    func flush() {
        guard let defaults else { return }
        saveTask?.cancel()
        let snapshot = archive
        guard let data = try? ShuttleArchiveStore.encode(snapshot) else {
            bootMessage = String(localized: "The diary could not be saved. Try the action again.")
            return
        }
        defaults.set(data, forKey: ShuttleArchiveStore.defaultsKey)
        Task.detached { @Sendable in
            shuttleWrite(data)
        }
    }

    func openReviewCover(_ key: String?) {
        cover = nil
        board = nil
        switch key {
        #if DEBUG && targetEnvironment(simulator)
        case "archived-year":
            cover = .cloth
        case "archived-on-this-day":
            cover = .onThisDay
        case "archived-gallery":
            cover = .gallery
        #endif
        case "log", "thread", "threadsheetview":
            cover = .thread
        case "goals", "cloth", "clothcoverview":
            cover = .cloth
        case "gallery", "gallerysheetview":
            cover = .gallery
        case "onthisday":
            cover = .onThisDay
        case "settings", "settingssheetview":
            cover = .settings
        case "hubview":
            board = "guide"
        case "dynamicsrail", "shed", "photospicker", "avaudiorecorder", "pass", "peel",
            "yyyymmdd", "passmark", "passed", "driftmark", "snarlmark", "slackmark", "bare",
            "onthisdaysheetview":
            board = key
        default:
            break
        }
    }

    private func commit(success: Bool) {
        guard defaults != nil else { return }
        if success && archive.hapticsEnabled {
            ShuttleHaptics.commit()
        }
        scheduleSave()
    }

    private func scheduleSave() {
        guard let defaults else { return }
        saveTask?.cancel()
        let snapshot = archive
        guard let data = try? ShuttleArchiveStore.encode(snapshot) else {
            bootMessage = String(localized: "The diary could not be saved. Try the action again.")
            return
        }
        defaults.set(data, forKey: ShuttleArchiveStore.defaultsKey)
        saveTask = Task {
            try? await Task.sleep(nanoseconds: 250_000_000)
            if Task.isCancelled { return }
            _ = await Task.detached { @Sendable () -> Bool in
                shuttleWrite(data)
            }.value
        }
    }

    private func routeIfNeeded() {
        guard archive.onboardingComplete else { return }
        guard !routed else { return }
        routed = true
        openReviewCover(ReviewLaunch.screen)
    }

    private func refreshFootprint() async {
        let size = await Task.detached { @Sendable () -> Int64 in
            shuttleFootprint()
        }.value
        footprint = size
    }

}

private struct ShuttleBootPayload: Sendable {
    var archive: ShuttleRootArchive
    var message: String?
    var defaultsData: Data?
    var markDemo: Bool
}

private func shuttleRead(defaultsData: Data?, seedAllowed: Bool, demoAlready: Bool) -> ShuttleBootPayload {
    let folder = (try? ShuttleArchiveStore.directory()) ?? URL(fileURLWithPath: NSTemporaryDirectory())
    let outcome = ShuttleArchiveStore.load(defaultsData: defaultsData, folder: folder)
    #if targetEnvironment(simulator)
    if seedAllowed && !demoAlready {
        let seeded = DemoSeed.archive(now: Date())
        let data = try? ShuttleArchiveStore.encode(seeded)
        if let data {
            _ = shuttleWrite(data)
        }
        return ShuttleBootPayload(archive: seeded, message: outcome.message, defaultsData: data, markDemo: true)
    }
    #else
    _ = seedAllowed
    _ = demoAlready
    #endif
    return ShuttleBootPayload(archive: outcome.archive, message: outcome.message, defaultsData: nil, markDemo: false)
}

private func shuttleWrite(_ data: Data) -> Bool {
    do {
        let folder = try ShuttleArchiveStore.directory()
        try ShuttleArchiveStore.writeFile(data, folder: folder)
        return true
    } catch {
        return false
    }
}

private func shuttleFootprint() -> Int64 {
    let folder = (try? ShuttleArchiveStore.directory()) ?? URL(fileURLWithPath: NSTemporaryDirectory())
    let media = (try? ShuttleArchiveStore.mediaDirectory()) ?? URL(fileURLWithPath: NSTemporaryDirectory())
    return ShuttleArchiveStore.footprint(folder: folder, media: media)
}

enum HubCover: String, Identifiable {
    case thread
    case gallery
    case onThisDay
    case settings
    case cloth

    var id: String { rawValue }
}

@MainActor
enum ShuttleHaptics {
    static func commit() {
        #if os(iOS)
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
        #endif
    }
}

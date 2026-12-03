import Foundation
#if os(iOS)
import UIKit
#if DEBUG && targetEnvironment(simulator)
import SwiftUI
#endif
#endif

/// Shared entry point for the existing review keys and the iOS capture set.
enum ReviewLaunch {
    static let argument = "-ReviewScreen"

    /// The key after `-ReviewScreen`, or nil on a normal launch.
    static var screen: String? {
        screen(from: ProcessInfo.processInfo.arguments)
    }

    /// Parses an argument list. Tests call this directly. The app calls `screen`.
    static func screen(from arguments: [String]) -> String? {
        guard let index = arguments.firstIndex(of: argument), index + 1 < arguments.count else {
            return nil
        }
        return arguments[index + 1]
    }

    /// Freeze UIKit transitions for review launches. No-op on watchOS.
    @MainActor
    static func disableAnimationsIfNeeded() {
        #if os(iOS)
        #if DEBUG && targetEnvironment(simulator)
        if captureKey != nil {
            UIView.setAnimationsEnabled(false)
            return
        }
        #endif
        if ProcessInfo.processInfo.arguments.contains(argument) {
            UIView.setAnimationsEnabled(false)
        }
        #endif
    }
}

#if DEBUG && targetEnvironment(simulator) && os(iOS)
extension ReviewLaunch {
    enum CaptureScreen: String {
        case flockHome = "flock-home"
        case comparison = "then-and-now"
        case album = "bird-album"
        case referencePortrait = "reference-portrait"
        case portraitDetail = "portrait-detail"
        case introduction = "flock-introduction"
        case archivedToday = "archived-today"
        case archivedYear = "archived-year"
        case archivedOnThisDay = "archived-on-this-day"
        case archivedGallery = "archived-gallery"
    }

    private static let indexedScreens: [CaptureScreen] = [
        .flockHome, .comparison, .album, .referencePortrait, .portraitDetail, .introduction
    ]

    static var captureKey: String? {
        let process = ProcessInfo.processInfo
        let arguments = process.arguments
        if let key = screen(from: arguments), !key.hasPrefix("-"), !key.isEmpty {
            return key
        }
        guard arguments.contains("-AppStoreScreenshots") || process.environment["APPSTORE_SCREENSHOTS"] == "1"
        else { return nil }
        let indexFlag = "-AppStoreScreenshotScreen"
        let value: String
        if let flag = arguments.firstIndex(of: indexFlag) {
            guard flag + 1 < arguments.count else { return nil }
            value = arguments[flag + 1]
        } else {
            value = process.environment["APPSTORE_SCREENSHOT_SCREEN"] ?? "0"
        }
        guard let index = Int(value), indexedScreens.indices.contains(index) else { return nil }
        return indexedScreens[index].rawValue
    }

    static let demoDirectory = FileManager.default.temporaryDirectory
        .appendingPathComponent("ShuttleReview", isDirectory: true)
        .appendingPathComponent(UUID().uuidString, isDirectory: true)
}

struct ReviewFlockRoot: View {
    let key: String

    @State private var prepared: Prepared?
    @State private var introductionFinished = false
    @State private var startFirstPortrait = false
    @State private var preparationFailed = false

    private var screen: ReviewLaunch.CaptureScreen? { .init(rawValue: key) }

    var body: some View {
        Group {
            if let prepared {
                if screen == .introduction && !introductionFinished {
                    FlockIntroduction(reviewPage: 2) { start in
                        startFirstPortrait = start
                        introductionFinished = true
                    }
                } else {
                    FlockView(
                        archive: prepared.flock, startFirstPortrait: startFirstPortrait,
                        reviewScreen: screen, challengePhoto: prepared.challengePhoto, diary: prepared.diary
                    )
                }
            } else if preparationFailed {
                ContentUnavailableView("Couldn’t load screenshot fixtures", systemImage: "photo")
            } else {
                FlockStyle.backdrop
            }
        }
        .preferredColorScheme(.dark)
        .transaction {
            $0.animation = nil
            $0.disablesAnimations = true
        }
        .task {
            guard ReviewLaunch.captureKey == key, prepared == nil, !preparationFailed else { return }
            ReviewLaunch.disableAnimationsIfNeeded()
            do {
                prepared = try await prepare()
            } catch {
                preparationFailed = true
            }
        }
    }

    private struct Prepared {
        let flock: FlockArchive
        let challengePhoto: Data?
        let diary: ShuttleStore?
    }

    private func prepare() async throws -> Prepared {
        let now = Date()
        let flock = FlockArchive(folder: ReviewLaunch.demoDirectory.appendingPathComponent("Flock-\(UUID())"))
        switch screen {
        case .introduction:
            return Prepared(flock: flock, challengePhoto: nil, diary: nil)
        case .flockHome, .comparison, .album, .referencePortrait, .portraitDetail:
            try seedFlock(flock, now: now)
            guard screen == .referencePortrait else {
                return Prepared(flock: flock, challengePhoto: nil, diary: nil)
            }
            guard let photo = PortraitMedia.prepare(try ReviewPhotos.challenge.data()) else {
                throw ReviewPhotos.FixtureError.unreadable
            }
            return Prepared(flock: flock, challengePhoto: photo, diary: nil)
        case .archivedToday, .archivedYear, .archivedOnThisDay, .archivedGallery, nil:
            let diary = ShuttleStore(reviewArchive: DemoSeed.archive(now: now))
            if screen == .archivedYear {
                diary.pass()
            } else if screen == .archivedGallery {
                await diary.attachPhoto(try ReviewPhotos.platform.data())
                guard diary.pendingPhoto != nil else { throw ReviewPhotos.FixtureError.unreadable }
                diary.pass()
                diary.shed(caption: "Market light on the way home")
                await diary.attachPhoto(try ReviewPhotos.market.data())
                guard diary.pendingPhoto != nil else { throw ReviewPhotos.FixtureError.unreadable }
                diary.pass()
            }
            return Prepared(flock: flock, challengePhoto: nil, diary: diary)
        }
    }

    private func seedFlock(_ flock: FlockArchive, now: Date) throws {
        func day(_ offset: Int) -> Int {
            BirdDay.key(BirdDay.localCalendar.date(byAdding: .day, value: offset, to: now) ?? now)
        }

        let maple = try flock.addBird(name: "Maple", firstDay: day(-42))
        let portraits: [(Int, ReviewPhotos, String)] = [
            (0, .mapleFirst, "Soft down along the neck."),
            (7, .mapleSecond, "The first wing feathers are coming in."),
            (21, .mapleThird, "A little taller on the same perch."),
            (28, .mapleFourth, "Copper feathers along the neck."),
            (35, .mapleLatest, "The copper feathers now reach the shoulders.")
        ]
        for (offset, photo, caption) in portraits {
            try flock.addPortrait(
                to: maple.id, day: day(offset - 42), caption: caption,
                photo: photo.data(), voice: nil, challenge: false
            )
        }

        let clover = try flock.addBird(name: "Clover", firstDay: day(-22))
        try flock.addPortrait(
            to: clover.id, day: day(-22), caption: "Pale feathers with dark flecks.",
            photo: ReviewPhotos.cloverFirst.data(), voice: nil, challenge: false
        )
        try flock.addPortrait(
            to: clover.id, day: day(-8), caption: "The collar pattern is clearer.",
            photo: ReviewPhotos.cloverLatest.data(), voice: nil, challenge: false
        )
    }
}
#endif

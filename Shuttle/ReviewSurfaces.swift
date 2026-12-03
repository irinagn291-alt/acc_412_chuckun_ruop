import SwiftUI
import UIKit

/// Review destinations beyond the hub, the log, and the year cover.
struct BoardToken: Identifiable, Hashable {
    var id: String
}

struct ReviewBoardHost: View {
    var id: String
    @ObservedObject var store: ShuttleStore

    var body: some View {
        switch id {
        case "guide":
            GuideCover(store: store)
        case "dynamicsrail":
            DynamicsRailScreen(store: store)
        case "shed":
            ShedFocusScreen(store: store)
        case "photospicker":
            PhotosPickerScreen(store: store)
        case "avaudiorecorder":
            AVAudioRecorderScreen(store: store)
        case "pass":
            PassScreen(store: store)
        case "peel":
            PeelScreen(store: store)
        case "yyyymmdd":
            YYYYMMDDScreen(store: store)
        case "passmark":
            PassMarkScreen(store: store)
        case "passed":
            PassedScreen(store: store)
        case "driftmark":
            DriftMarkScreen(store: store)
        case "snarlmark":
            SnarlMarkScreen(store: store)
        case "slackmark":
            SlackMarkScreen(store: store)
        case "bare":
            BareScreen()
        case "onthisdaysheetview":
            OnThisDaySheetViewScreen(store: store)
        default:
            GuideCover(store: store)
        }
    }
}

struct DynamicsRailScreen: View {
    @ObservedObject var store: ShuttleStore
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var picked: UUID?

    var body: some View {
        let beads = reviewBeads(store: store)
        BoardShell(title: String(localized: "Rail")) {
            Text("Today is open. Seat it, or open a filed day.")
                .font(ShuttleChrome.font(.body))
                .foregroundStyle(DesignTokens.ink)
                .fixedSize(horizontal: false, vertical: true)
            DynamicsRailView(beads: beads, pulseToken: 0, reduceMotion: reduceMotion) { bead in
                picked = bead.id
            }
            if let bead = beads.first(where: { $0.id == picked }) {
                Text(bead.caption)
                    .font(ShuttleChrome.font(.body))
                    .foregroundStyle(DesignTokens.ink)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Button("Seat today") { store.pass() }
                .buttonStyle(ShuttleButtonStyle(role: .primary))
                .disabled(store.phase != .open)
        }
    }
}

struct PhotosPickerScreen: View {
    @ObservedObject var store: ShuttleStore

    var body: some View {
        GallerySheetView(store: store)
    }
}

struct AVAudioRecorderScreen: View {
    @ObservedObject var store: ShuttleStore
    @StateObject private var voice = VoiceRecorderController()

    var body: some View {
        BoardShell(title: String(localized: "Voice")) {
            Text("A voice note stays on this device and rides with the day you seat.")
                .font(ShuttleChrome.font(.body))
                .foregroundStyle(DesignTokens.ink)
                .fixedSize(horizontal: false, vertical: true)
            if voice.denied {
                Text("The microphone is off. Open Settings to record, or seat the day with a photo.")
                    .font(ShuttleChrome.font(.body))
                    .foregroundStyle(DesignTokens.ink)
                    .fixedSize(horizontal: false, vertical: true)
                Button("Open Settings") {
                    if let url = URL(string: UIApplication.openSettingsURLString) {
                        UIApplication.shared.open(url)
                    }
                }
                .buttonStyle(ShuttleButtonStyle(role: .ghost))
            }
            if let failure = voice.failure {
                Text(failure)
                    .font(ShuttleChrome.font(.body))
                    .foregroundStyle(DesignTokens.ink)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Button(voice.isRecording ? "Stop" : "Record a voice note") {
                Task { @MainActor in await voice.toggle() }
            }
            .buttonStyle(ShuttleButtonStyle(role: .primary))
            .disabled(store.phase != .open && !voice.isRecording)
            if voiceNotes.isEmpty {
                Image("shu_BareLoomCutout")
                    .resizable()
                    .scaledToFit()
                    .frame(maxHeight: ShuttleChrome.steps(24))
                    .accessibilityHidden(true)
                Text("No voice note is attached yet.")
                    .font(ShuttleChrome.font(.title))
                    .foregroundStyle(DesignTokens.ink)
                    .fixedSize(horizontal: false, vertical: true)
            } else {
                ForEach(voiceNotes) { mark in
                    filedRow(mark)
                }
            }
        }
        .onChange(of: voice.isRecording) { _, recording in
            guard !recording, let url = voice.pendingFile else { return }
            Task { @MainActor in
                await store.attachVoice(url)
                voice.pendingFile = nil
            }
        }
    }

    private var voiceNotes: [ThreadMark] {
        store.archive.marks.filter { $0.voiceFile != nil }
    }
}

struct PassScreen: View {
    @ObservedObject var store: ShuttleStore

    var body: some View {
        BoardShell(title: String(localized: "Seat")) {
            Text(ShuttleFormat.dayStamp(store.todayKey))
                .font(ShuttleChrome.font(.hero))
                .foregroundStyle(DesignTokens.ink)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .fixedSize(horizontal: false, vertical: true)
            diaryPreview(mark: openMark, fallback: String(localized: "Write a line on the studio, then seat the day."))
            if let refusal = store.refusalMessage {
                Text(refusal)
                    .font(ShuttleChrome.font(.body))
                    .foregroundStyle(DesignTokens.ink)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Button("Seat today") { store.pass() }
                .buttonStyle(ShuttleButtonStyle(role: .primary))
                .disabled(store.phase != .open)
        }
    }

    private var openMark: ThreadMark? {
        store.archive.marks.last { $0.dayKey == store.todayKey && $0.kind == .shed }
    }
}

struct PeelScreen: View {
    @ObservedObject var store: ShuttleStore

    var body: some View {
        BoardShell(title: String(localized: "Undo")) {
            if let last = latestFiled {
                let stamp = ShuttleFormat.dayStamp(last.dayKey)
                Text("Restore \(stamp) to an open day.")
                    .font(ShuttleChrome.font(.title))
                    .foregroundStyle(DesignTokens.ink)
                    .fixedSize(horizontal: false, vertical: true)
                diaryPreview(mark: last, fallback: String(localized: "Filed day."))
                Button("Undo last") { store.peel() }
                    .buttonStyle(ShuttleButtonStyle(role: .primary))
            } else {
                Text("No filing is waiting to reopen.")
                    .font(ShuttleChrome.font(.title))
                    .foregroundStyle(DesignTokens.ink)
                    .fixedSize(horizontal: false, vertical: true)
                Text("Seat a day on the timeline, then come back to restore it.")
                    .font(ShuttleChrome.font(.body))
                    .foregroundStyle(DesignTokens.ink)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private var latestFiled: ThreadMark? {
        store.archive.marks.last { $0.dayKey == store.todayKey && $0.kind == .pass }
            ?? store.archive.marks.last { $0.kind == .pass }
    }
}

struct YYYYMMDDScreen: View {
    @ObservedObject var store: ShuttleStore

    var body: some View {
        BoardShell(title: String(localized: "Day key")) {
            Text(ShuttleFormat.dayKeyLabel(store.todayKey))
                .font(ShuttleChrome.font(.hero))
                .foregroundStyle(DesignTokens.accent)
                .lineLimit(1)
                .minimumScaleFactor(0.5)
                .fixedSize(horizontal: false, vertical: true)
            Text("The year stores each day as an eight digit key. This month is below.")
                .font(ShuttleChrome.font(.body))
                .foregroundStyle(DesignTokens.ink)
                .fixedSize(horizontal: false, vertical: true)
            ForEach(monthKeys, id: \.self) { key in
                HStack {
                    Text(ShuttleFormat.dayKeyLabel(key))
                        .font(ShuttleChrome.font(.label))
                        .foregroundStyle(DesignTokens.ink)
                        .lineLimit(1)
                    Spacer(minLength: ShuttleChrome.steps(1))
                    Text(ShuttleFormat.count(store.cloth[key] ?? 0))
                        .font(ShuttleChrome.font(.title))
                        .foregroundStyle((store.cloth[key] ?? 0) == 0 ? DesignTokens.muted : DesignTokens.accent)
                }
                .frame(minHeight: 44)
            }
        }
    }

    private var monthKeys: [Int] {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        guard let interval = calendar.dateInterval(of: .month, for: today) else { return [] }
        var keys: [Int] = []
        var date = interval.start
        while date < interval.end {
            keys.append(DayKey.make(date, calendar: calendar))
            guard let next = calendar.date(byAdding: .day, value: 1, to: date) else { break }
            date = next
        }
        return keys
    }
}

struct PassMarkScreen: View {
    @ObservedObject var store: ShuttleStore

    var body: some View {
        filingList(title: String(localized: "Filed"), marks: store.archive.marks.filter { $0.kind == .pass })
    }
}

struct PassedScreen: View {
    @ObservedObject var store: ShuttleStore

    var body: some View {
        filingList(title: String(localized: "Seated"), marks: ShedFoldReducer.passedBeads(marks: store.archive.marks))
    }
}

struct DriftMarkScreen: View {
    @ObservedObject var store: ShuttleStore

    var body: some View {
        MarkAuditScreen(store: store, kind: .drift, title: String(localized: "Midnight"))
    }
}

struct SnarlMarkScreen: View {
    @ObservedObject var store: ShuttleStore

    var body: some View {
        MarkAuditScreen(store: store, kind: .snarl, title: String(localized: "Already open"))
    }
}

struct SlackMarkScreen: View {
    @ObservedObject var store: ShuttleStore

    var body: some View {
        MarkAuditScreen(store: store, kind: .slack, title: String(localized: "Still closed"))
    }
}

struct BareScreen: View {
    var body: some View {
        BoardShell(title: String(localized: "Empty")) {
            Image("shu_EmptyHome")
                .resizable()
                .scaledToFit()
                .frame(maxHeight: ShuttleChrome.steps(28))
                .accessibilityHidden(true)
            Text("Nothing is filed yet.")
                .font(ShuttleChrome.font(.title))
                .foregroundStyle(DesignTokens.ink)
                .fixedSize(horizontal: false, vertical: true)
            Text("Write a line on the studio tray to open today, then seat the day.")
                .font(ShuttleChrome.font(.body))
                .foregroundStyle(DesignTokens.ink)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}

struct ShedFocusScreen: View {
    @ObservedObject var store: ShuttleStore
    @State private var caption = ""
    @FocusState private var focused: Bool

    var body: some View {
        BoardShell(title: String(localized: "Line")) {
            Text(ShuttleFormat.dayStamp(store.todayKey))
                .font(ShuttleChrome.font(.title))
                .foregroundStyle(DesignTokens.ink)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
            Text(store.phase == .open ? "Edit the line, then seat the day." : "Write the line for today.")
                .font(ShuttleChrome.font(.body))
                .foregroundStyle(DesignTokens.ink)
                .fixedSize(horizontal: false, vertical: true)
            ShedComposerBar(caption: $caption, focused: $focused)
            diaryPreview(
                mark: store.archive.marks.last { $0.dayKey == store.todayKey && $0.kind == .shed },
                fallback: caption.isEmpty ? "The line shows here before you seat it." : caption
            )
            Button(store.phase == .open ? "Seat today" : "Open today") {
                focused = false
                if store.phase == .open {
                    store.reviseOpenLine(caption)
                    store.pass()
                } else {
                    store.shed(caption: caption)
                }
            }
            .buttonStyle(ShuttleButtonStyle(role: .primary))
            .disabled(store.phase != .open && caption.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            if let refusal = store.refusalMessage {
                Text(refusal)
                    .font(ShuttleChrome.font(.body))
                    .foregroundStyle(DesignTokens.ink)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .onAppear {
            caption = store.archive.marks.last(where: { $0.dayKey == store.todayKey && $0.kind == .shed })?.caption ?? ""
        }
    }
}

struct GuideCover: View {
    @ObservedObject var store: ShuttleStore

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: ShuttleChrome.steps(2)) {
                    Image("shu_Onboarding1")
                        .resizable()
                        .scaledToFit()
                        .frame(maxHeight: ShuttleChrome.steps(28))
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .accessibilityHidden(true)
                    Text("File today on your timeline.")
                        .font(ShuttleChrome.font(.title))
                        .foregroundStyle(DesignTokens.ink)
                        .fixedSize(horizontal: false, vertical: true)
                    Text(ShuttleFormat.dayStamp(store.todayKey))
                        .font(ShuttleChrome.font(.hero))
                        .foregroundStyle(DesignTokens.accent)
                        .lineLimit(1)
                        .minimumScaleFactor(0.5)
                    Text("A line opens the day. Seating files it. Photos and voice stay on this device.")
                        .font(ShuttleChrome.font(.body))
                        .foregroundStyle(DesignTokens.ink)
                        .fixedSize(horizontal: false, vertical: true)
                    if let line = store.archive.marks.last(where: { $0.dayKey == store.todayKey && $0.kind == .shed })?.caption, !line.isEmpty {
                        Text(line)
                            .font(ShuttleChrome.font(.body))
                            .foregroundStyle(DesignTokens.ink)
                            .fixedSize(horizontal: false, vertical: true)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(ShuttleChrome.steps(2))
                            .shuttleCard()
                    }
                }
                .padding(ShuttleChrome.steps(2))
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .background(DesignTokens.bg)
            .navigationTitle("Guide")
            .navigationBarTitleDisplayMode(.inline)
            .safeAreaInset(edge: .bottom) {
                Button(store.phase == .closed ? "Open today" : "Continue") {
                    if store.phase == .closed {
                        let line = "Platform quiet, late train, cold rail in my pocket."
                        store.shed(caption: line)
                    }
                    store.board = nil
                }
                .buttonStyle(ShuttleButtonStyle(role: .primary))
                .padding(ShuttleChrome.steps(2))
                .background(DesignTokens.bg)
            }
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Close") { store.board = nil }
                        .frame(minHeight: 44)
                }
            }
        }
        .tint(DesignTokens.accent)
    }
}

struct MarkAuditScreen: View {
    @ObservedObject var store: ShuttleStore
    var kind: MarkKind
    var title: String

    var body: some View {
        let rows = store.archive.marks.filter { $0.kind == kind }
        BoardShell(title: title) {
            if rows.isEmpty {
                Image("shu_WarpSealCutout")
                    .resizable()
                    .scaledToFit()
                    .frame(maxHeight: ShuttleChrome.steps(24))
                    .accessibilityHidden(true)
                Text("None of these notes are on the diary yet.")
                    .font(ShuttleChrome.font(.title))
                    .foregroundStyle(DesignTokens.ink)
                    .fixedSize(horizontal: false, vertical: true)
                Text("They appear when a day is left open overnight, opened twice, or seated while closed.")
                    .font(ShuttleChrome.font(.body))
                    .foregroundStyle(DesignTokens.ink)
                    .fixedSize(horizontal: false, vertical: true)
            } else {
                ForEach(rows) { mark in
                    filedRow(mark)
                }
            }
        }
    }
}

private struct BoardShell<Content: View>: View {
    var title: String
    @ViewBuilder var content: () -> Content
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: ShuttleChrome.steps(2)) {
                    content()
                }
                .padding(ShuttleChrome.steps(2))
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .scrollDismissesKeyboard(.interactively)
            .background(DesignTokens.bg)
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Close") { dismiss() }
                        .frame(minHeight: 44)
                }
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("Done") {
                        UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
                    }
                }
            }
        }
        .tint(DesignTokens.accent)
    }
}

@MainActor
@ViewBuilder
private func filingList(title: String, marks: [ThreadMark]) -> some View {
    BoardShell(title: title) {
        if marks.isEmpty {
            Text("Nothing is filed yet.")
                .font(ShuttleChrome.font(.title))
                .foregroundStyle(DesignTokens.ink)
                .fixedSize(horizontal: false, vertical: true)
            Text("Seat an open day and it will show up here.")
                .font(ShuttleChrome.font(.body))
                .foregroundStyle(DesignTokens.ink)
                .fixedSize(horizontal: false, vertical: true)
        } else {
            ForEach(marks) { mark in
                filedRow(mark)
            }
        }
    }
}

@MainActor
private func filedRow(_ mark: ThreadMark) -> some View {
    VStack(alignment: .leading, spacing: ShuttleChrome.steps(1)) {
        Text(ShuttleFormat.dayStamp(mark.dayKey))
            .font(ShuttleChrome.font(.title))
            .foregroundStyle(DesignTokens.ink)
            .lineLimit(1)
            .minimumScaleFactor(0.6)
        if !mark.caption.isEmpty {
            Text(mark.caption)
                .font(ShuttleChrome.font(.body))
                .foregroundStyle(DesignTokens.ink)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
    .frame(maxWidth: .infinity, alignment: .leading)
    .padding(ShuttleChrome.steps(2))
    .shuttleCard()
}

@MainActor
private func reviewBeads(store: ShuttleStore) -> [RailBead] {
    let passes = ShedFoldReducer.passedBeads(marks: store.archive.marks).suffix(6)
    var rows = passes.map { mark in
        RailBead(
            id: mark.id,
            dayKey: mark.dayKey,
            caption: mark.caption.isEmpty ? String(localized: "Filed day") : mark.caption,
            stamp: ShuttleFormat.dayStamp(mark.dayKey),
            open: false
        )
    }
    if store.phase == .open, let shed = store.archive.marks.last(where: { $0.dayKey == store.todayKey && $0.kind == .shed }) {
        rows.insert(
            RailBead(
                id: shed.id,
                dayKey: shed.dayKey,
                caption: shed.caption.isEmpty ? String(localized: "Open day") : shed.caption,
                stamp: ShuttleFormat.dayStamp(shed.dayKey),
                open: true
            ),
            at: 0
        )
    }
    return Array(rows)
}

@MainActor
private func diaryPreview(mark: ThreadMark?, fallback: String) -> some View {
    let caption = mark?.caption.isEmpty == false ? mark?.caption ?? fallback : fallback
    return VStack(alignment: .leading, spacing: ShuttleChrome.steps(1)) {
        Text(caption)
            .font(ShuttleChrome.font(.title))
            .foregroundStyle(DesignTokens.ink)
            .fixedSize(horizontal: false, vertical: true)
        Text(mark.map { $0.createdAt.formatted(date: .abbreviated, time: .shortened) } ?? String(localized: "Not seated yet"))
            .font(ShuttleChrome.font(.body))
            .foregroundStyle(DesignTokens.ink)
        Text(mark?.photoFile == nil ? "No photo attached" : "Photo attached")
            .font(ShuttleChrome.font(.body))
            .foregroundStyle(DesignTokens.ink)
        Text(mark?.voiceFile == nil ? "No voice note" : "Voice note attached")
            .font(ShuttleChrome.font(.body))
            .foregroundStyle(DesignTokens.ink)
    }
    .frame(maxWidth: .infinity, minHeight: 220, alignment: .topLeading)
    .padding(ShuttleChrome.steps(2))
    .shuttleCard()
}

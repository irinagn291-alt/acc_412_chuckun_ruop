import SwiftUI

/// Hub keeps the dynamics rail and the studio tray mounted. Sheets and cloth leave from here.
struct HubView: View {
    @ObservedObject var store: ShuttleStore
    @StateObject private var voice = VoiceRecorderController()
    @FocusState private var captionFocused: Bool
    @State private var caption = ""
    @State private var pulse = 0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: ShuttleChrome.steps(2)) {
                header
                if let boot = store.bootMessage {
                    errorBand(boot) { Task { await store.retryLoad() } }
                }
                rail
                StudioTrayView(store: store, voice: voice, caption: $caption, focused: $captionFocused, onPassed: {
                    pulse += 1
                })
            }
            .padding(.horizontal, ShuttleChrome.steps(2))
            .padding(.bottom, ShuttleChrome.steps(2))
        }
        .background(DesignTokens.bg.ignoresSafeArea())
        .scrollDismissesKeyboard(.interactively)
        .onAppear {
            if store.phase == .open {
                caption = openCaption
            }
            store.rollMidnight()
        }
        .onChange(of: scenePhase) { _, phase in
            if phase != .active {
                voice.stop()
                store.flush()
            } else {
                store.rollMidnight()
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: .NSCalendarDayChanged)) { _ in
            store.rollMidnight()
        }
        #if DEBUG && targetEnvironment(simulator)
        .task {
            store.routeCaptureIfNeeded()
        }
        #endif
        .sheet(item: sheetBinding) { cover in
            sheet(for: cover)
        }
        .fullScreenCover(isPresented: clothPresented) {
            ClothCoverView(store: store)
        }
        .fullScreenCover(item: boardBinding) { token in
            ReviewBoardHost(id: token.id, store: store)
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: ShuttleChrome.steps(1)) {
            Text("TODAY")
                .font(ShuttleChrome.font(.micro))
                .tracking(1.1)
                .foregroundStyle(DesignTokens.muted)
            Text(ShuttleFormat.dayStamp(store.todayKey))
                .font(ShuttleChrome.font(.hero))
                .foregroundStyle(DesignTokens.ink)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .fixedSize(horizontal: false, vertical: true)
            Text(headline)
                .font(ShuttleChrome.font(.body))
                .foregroundStyle(DesignTokens.ink)
                .fixedSize(horizontal: false, vertical: true)
            HStack(alignment: .firstTextBaseline, spacing: ShuttleChrome.steps(2)) {
                Text(ShuttleFormat.count(store.yearFiled))
                    .font(ShuttleChrome.font(.title))
                    .foregroundStyle(DesignTokens.accent)
                    .monospacedDigit()
                Text("days filed this year")
                    .font(ShuttleChrome.font(.body))
                    .foregroundStyle(DesignTokens.muted)
            }
            .accessibilityElement(children: .combine)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: ShuttleChrome.steps(1)) {
                    WarpChipView(count: store.yearFiled) { store.cover = .cloth }
                    Button { store.cover = .onThisDay } label: {
                        ShuttleChip(
                            title: "On this day \(ShuttleFormat.count(store.onThisDay.count))",
                            systemImage: "calendar"
                        )
                    }
                    .buttonStyle(.plain)
                    Button { store.cover = .thread } label: {
                        ShuttleChip(title: String(localized: "Log"), systemImage: "list.bullet")
                    }
                    .buttonStyle(.plain)
                    Button { store.cover = .gallery } label: {
                        ShuttleChip(title: String(localized: "Gallery"), systemImage: "photo.on.rectangle")
                    }
                    .buttonStyle(.plain)
                    Button { store.cover = .settings } label: {
                        ShuttleChip(title: String(localized: "Settings"), systemImage: "gearshape")
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .padding(.top, ShuttleChrome.steps(1))
    }

    private var rail: some View {
        Group {
            if store.bare && store.phase == .closed {
                barePage
            } else {
                VStack(alignment: .leading, spacing: ShuttleChrome.steps(1)) {
                    if let open = beads.first(where: \.open) {
                        Button {
                            captionFocused = true
                        } label: {
                            BeadCard(bead: open, prominent: true)
                        }
                        .buttonStyle(.plain)
                    }
                    if !pastBeads.isEmpty {
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(alignment: .top, spacing: ShuttleChrome.steps(1)) {
                                ForEach(pastBeads) { bead in
                                    Button {
                                        store.cover = .thread
                                    } label: {
                                        BeadCard(bead: bead, prominent: false)
                                    }
                                    .buttonStyle(.plain)
                                    .frame(width: 260)
                                }
                            }
                        }
                    }
                }
                .animation(reduceMotion ? .easeOut(duration: ShuttleChrome.fade) : nil, value: pulse)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var pastBeads: [RailBead] {
        beads.filter { !$0.open }
    }

    private var barePage: some View {
        VStack(alignment: .leading, spacing: ShuttleChrome.steps(2)) {
            Image("shu_EmptyHome")
                .resizable()
                .scaledToFit()
                .frame(maxWidth: 220, maxHeight: 220)
                .accessibilityHidden(true)
            Text("Nothing is filed yet.")
                .font(ShuttleChrome.font(.title))
                .foregroundStyle(DesignTokens.ink)
                .fixedSize(horizontal: false, vertical: true)
            Text("Write a line and open the day. It lands on the rail, then you seat it into the year.")
                .font(ShuttleChrome.font(.body))
                .foregroundStyle(DesignTokens.ink)
                .fixedSize(horizontal: false, vertical: true)
            Button("Open today") {
                store.shed(caption: caption.isEmpty ? String(localized: "A first day on the timeline.") : caption)
            }
            .buttonStyle(ShuttleButtonStyle(role: .primary))
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .padding(ShuttleChrome.steps(2))
        .shuttleCard()
    }

    private var beads: [RailBead] {
        let passes = ShedFoldReducer.passedBeads(marks: store.archive.marks).suffix(6)
        var rows = passes.map { mark in
            RailBead(
                id: mark.id,
                dayKey: mark.dayKey,
                caption: mark.caption.isEmpty ? "Seated pass" : mark.caption,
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
        return rows
    }

    private var headline: String {
        switch store.phase {
        case .open:
            return String(localized: "Today is open. Seat it from the studio.")
        case .closed:
            return String(localized: "Today is closed. Write a line, then open the day.")
        case .passed:
            return String(localized: "This day is filed. Undo it if you filed too soon.")
        }
    }

    private var openCaption: String {
        store.archive.marks.last(where: { $0.dayKey == store.todayKey && $0.kind == .shed })?.caption ?? ""
    }

    private var sheetBinding: Binding<HubCover?> {
        Binding(
            get: {
                guard let cover = store.cover, cover != .cloth else { return nil }
                return cover
            },
            set: { store.cover = $0 }
        )
    }

    private var boardBinding: Binding<BoardToken?> {
        Binding(
            get: { store.board.map(BoardToken.init(id:)) },
            set: { store.board = $0?.id }
        )
    }

    private var clothPresented: Binding<Bool> {
        Binding(
            get: { store.cover == .cloth },
            set: { if !$0 { store.cover = nil } }
        )
    }

    @ViewBuilder
    private func sheet(for cover: HubCover) -> some View {
        switch cover {
        case .thread:
            ThreadSheetView(store: store)
        case .gallery:
            GallerySheetView(store: store)
        case .onThisDay:
            OnThisDaySheetView(store: store)
        case .settings:
            SettingsSheetView(store: store)
        case .cloth:
            EmptyView()
        }
    }

    private func errorBand(_ message: String, retry: @escaping () -> Void) -> some View {
        VStack(alignment: .leading, spacing: ShuttleChrome.steps(1)) {
            Text(message)
                .font(ShuttleChrome.font(.body))
                .foregroundStyle(DesignTokens.ink)
                .fixedSize(horizontal: false, vertical: true)
            Button("Retry", action: retry)
                .buttonStyle(ShuttleButtonStyle(role: .ghost))
        }
        .padding(ShuttleChrome.steps(2))
        .shuttleCard()
    }
}

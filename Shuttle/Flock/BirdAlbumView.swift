import AVKit
import SwiftUI

struct BirdAlbumView: View {
    private enum Sheet: String, Identifiable {
        case portrait, challenge
        var id: String { rawValue }
    }

    let initialBird: Bird
    @ObservedObject var archive: FlockArchive
    var openEditorOnAppear = false
    @State private var didOpenEditor = false
    @State private var season: Int?
    @State private var sheet: Sheet?
    @State private var comparing = false
    @State private var contactSheet: URL?
    @State private var exporting = false
    @State private var exportFailed = false

    #if DEBUG && targetEnvironment(simulator)
    @State private var reviewChallengePhoto: Data?
    #endif

    init(initialBird: Bird, archive: FlockArchive, openEditorOnAppear: Bool = false) {
        self.initialBird = initialBird
        self.archive = archive
        self.openEditorOnAppear = openEditorOnAppear
    }

    #if DEBUG && targetEnvironment(simulator)
    init(initialBird: Bird, archive: FlockArchive, reviewChallengePhoto: Data) {
        self.init(initialBird: initialBird, archive: archive)
        _reviewChallengePhoto = State(initialValue: reviewChallengePhoto)
        _sheet = State(initialValue: .challenge)
    }
    #endif

    private var bird: Bird { archive.birds.first { $0.id == initialBird.id } ?? initialBird }
    private var currentWeek: Int { bird.week(on: BirdDay.today) }
    private var currentSeason: Int { currentWeek / Bird.weeksPerSeason }
    private var shownSeason: Int { min(season ?? currentSeason, currentSeason) }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                PortraitPair(bird: bird, archive: archive)
                actions
                coverage
                weeklyChallenge
                timeline
            }
            .frame(maxWidth: 970, alignment: .leading)
            .padding(22)
            .frame(maxWidth: .infinity)
        }
        .background { FlockStyle.backdrop }
        .foregroundStyle(FlockStyle.paper)
        .toolbar(.visible, for: .navigationBar)
        .navigationTitle(bird.name)
        .navigationBarTitleDisplayMode(.inline)
        .task {
            if openEditorOnAppear && !didOpenEditor {
                didOpenEditor = true
                sheet = .portrait
            }
        }
        .sheet(item: $sheet, onDismiss: clearReviewDraft) { destination in
            editor(destination)
        }
        .fullScreenCover(isPresented: $comparing) {
            PortraitComparison(bird: bird, archive: archive)
        }
        .onChange(of: bird.portraits) { _, _ in contactSheet = nil }
        .alert("Couldn’t create the contact sheet", isPresented: $exportFailed) { Button("OK", role: .cancel) {} }
    }

    @ViewBuilder
    private func editor(_ destination: Sheet) -> some View {
        #if DEBUG && targetEnvironment(simulator)
        if destination == .challenge, let reviewChallengePhoto {
            PortraitEditor(bird: bird, archive: archive, reviewPhoto: reviewChallengePhoto)
        } else {
            PortraitEditor(bird: bird, archive: archive, challenge: destination == .challenge)
        }
        #else
        PortraitEditor(bird: bird, archive: archive, challenge: destination == .challenge)
        #endif
    }

    private func clearReviewDraft() {
        #if DEBUG && targetEnvironment(simulator)
        reviewChallengePhoto = nil
        #endif
    }

    private var actions: some View {
        VStack(alignment: .leading, spacing: 9) {
            HStack {
            Button { sheet = .portrait } label: { Label("Add portrait", systemImage: "plus") }
                .buttonStyle(LabButton(primary: true))
                .disabled(exporting)
            if bird.timeline.count > 1 {
                Button { comparing = true } label: { Label("Then and now", systemImage: "rectangle.split.2x1") }
                    .buttonStyle(LabButton())
            }
            }
            if let contactSheet {
                ShareLink(item: contactSheet) { Label("Share contact sheet (PDF)", systemImage: "square.and.arrow.up") }
                    .buttonStyle(LabButton())
            } else if !bird.timeline.isEmpty {
                Button {
                    exporting = true
                    Task {
                        defer { exporting = false }
                        do { contactSheet = try await ContactSheet.make(bird: bird, archive: archive) }
                        catch { exportFailed = true }
                    }
                } label: {
                    if exporting { ProgressView() }
                    else { Label("Prepare contact sheet (PDF)", systemImage: "doc.richtext") }
                }
                .buttonStyle(LabButton())
                .disabled(exporting)
            }
        }
    }

    private var weeklyChallenge: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("This week").font(.system(.title2, design: .serif, weight: .semibold)).accessibilityAddTraits(.isHeader)
            Text(PortraitPrompts.assignments[currentWeek % PortraitPrompts.assignments.count].text)
            if bird.firstPortrait != nil {
                if bird.challengeCompleted(in: currentWeek) {
                    Label("First portrait angle repeated this week", systemImage: "checkmark.circle.fill")
                } else {
                    Button { sheet = .challenge } label: { Label("Repeat the first portrait", systemImage: "camera.viewfinder") }
                        .buttonStyle(LabButton())
                        .disabled(exporting)
                }
            } else {
                Text("Save the first portrait to unlock the weekly repeat-angle challenge.")
                    .foregroundStyle(.secondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(FlockStyle.surface)
        .overlay(alignment: .leading) { Rectangle().fill(FlockStyle.amber).frame(width: 2) }
    }

    private var coverage: some View {
        let weeks = bird.coverage(season: shownSeason, today: BirdDay.today)
        let covered = weeks.filter { if case .photographed = $0.status { true } else { false } }.count
        return VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Weekly coverage").font(.system(.title2, design: .serif, weight: .semibold))
                    .accessibilityAddTraits(.isHeader)
                Spacer()
                if currentSeason > 0 {
                    Menu {
                        ForEach(0...currentSeason, id: \.self) { index in
                            Button("Season \(index + 1)") { season = index }
                        }
                    } label: { Text("Season \(shownSeason + 1)") }
                }
            }
            Text("\(covered) of \(Bird.weeksPerSeason) weeks photographed")
                .foregroundStyle(.secondary)
            if bird.completedSeasons.contains(shownSeason) {
                Label("Achievement earned: Full Season", systemImage: "rosette").font(.headline)
            }
            ScrollView(.horizontal) {
                HStack(alignment: .top, spacing: 8) {
                    ForEach(weeks) { week in
                        weekPrint(week)
                    }
                }
                .padding(9)
                .background(alignment: .center) {
                    Canvas { context, size in
                        for x in stride(from: 6.0, to: size.width, by: 13.0) {
                            for y in [2.0, size.height - 5] {
                                context.fill(Path(roundedRect: CGRect(x: x, y: y, width: 7, height: 3), cornerRadius: 1),
                                             with: .color(FlockStyle.muted.opacity(0.52)))
                            }
                        }
                    }
                    .background(FlockStyle.ink)
                    .accessibilityHidden(true)
                }
            }

        }
    }

    private func weekPrint(_ week: WeekCoverage) -> some View {
        let photo = bird.timeline.first { bird.week(on: $0.day) == week.id }
        return VStack(alignment: .leading, spacing: 5) {
            Text("Week \(week.id % Bird.weeksPerSeason + 1)").font(FlockStyle.edgeType())
            Rectangle()
                .fill(FlockStyle.lab)
                .frame(height: 76)
                .overlay {
                    if let photo {
                        PortraitImage(url: try? archive.photoURL(photo), label: String(localized: "Week portrait"), fill: true)
                    } else {
                        Rectangle().strokeBorder(FlockStyle.muted.opacity(0.7), style: StrokeStyle(lineWidth: 1, dash: [4, 4]))
                            .padding(5)
                        Image(systemName: statusIcon(week.status))
                            .font(.subheadline)
                            .foregroundStyle(week.status == .missed ? FlockStyle.amber : FlockStyle.muted)
                    }
                }
                .clipped()
                .accessibilityHidden(true)
            Text(BirdDay.label(week.day)).font(FlockStyle.edgeType())
            Text(statusLabel(week.status)).font(.caption2.weight(.medium))
        }
        .padding(6)
        .frame(width: 108, alignment: .leading)
        .background(FlockStyle.paper)
        .foregroundStyle(FlockStyle.ink)
        .accessibilityElement(children: .combine)
    }

    private var timeline: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Album").font(.system(.title2, design: .serif, weight: .semibold)).accessibilityAddTraits(.isHeader)
            if bird.timeline.isEmpty {
                Text("Your portraits will appear here in date order.").foregroundStyle(.secondary)
            } else {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 250), spacing: 14)], spacing: 14) {
                    ForEach(bird.timeline) { portrait in
                        NavigationLink {
                            PortraitDetail(bird: bird, portrait: portrait, archive: archive)
                        } label: {
                            VStack(alignment: .leading, spacing: 8) {
                                ContactPrint(heading: bird.name, date: BirdDay.label(portrait.day),
                                             url: try? archive.photoURL(portrait))
                                if !portrait.caption.isEmpty { Text(portrait.caption).lineLimit(4) }
                                if portrait.hasVoice { Label("Voice note", systemImage: "waveform").font(.caption) }
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(.bottom, 8)
                            .foregroundStyle(FlockStyle.paper)
                            .accessibilityElement(children: .combine)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }

    private func statusLabel(_ status: WeekCoverage.Status) -> String {
        switch status {
        case .photographed(let count): String(localized: "\(count) portraits")
        case .missed: String(localized: "Missed")
        case .current: String(localized: "This week")
        case .upcoming: String(localized: "Upcoming")
        }
    }

    private func statusIcon(_ status: WeekCoverage.Status) -> String {
        switch status {
        case .photographed: "checkmark.circle.fill"
        case .missed: "minus.circle"
        case .current: "circle.dotted"
        case .upcoming: "circle"
        }
    }
}

struct PortraitImage: View {
    let url: URL?
    let label: String
    var showsPlaceholder = true
    var fill = false
    @State private var photo: UIImage?

    var body: some View {
        Color.black.opacity(showsPlaceholder ? 0.06 : 0)
            .overlay {
                if let photo {
                    Image(uiImage: photo).resizable().aspectRatio(contentMode: fill ? .fill : .fit)
                } else if showsPlaceholder {
                    Image(systemName: "photo").foregroundStyle(.secondary)
                }
            }
             .clipped()
            .accessibilityLabel(label)
            .task(id: url) {
                photo = nil
                guard let url else { return }
                let thumbnail = await Task.detached { PortraitMedia.thumbnail(url) }.value
                guard !Task.isCancelled else { return }
                photo = thumbnail
            }
    }
}

struct PortraitDetail: View {
    let bird: Bird
    let portrait: Portrait
    let archive: FlockArchive
    @State private var player: AVPlayer?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                PortraitImage(url: try? archive.photoURL(portrait), label: String(localized: "Portrait of \(bird.name)"))
                    .frame(height: 370)
                Text(BirdDay.label(portrait.day)).font(.title2.bold())
                if !portrait.caption.isEmpty { Text(portrait.caption) }
                if let player {
                    VideoPlayer(player: player)
                        .frame(height: 110)
                        .accessibilityLabel("Voice note player")
                }
            }
            .padding()
            .frame(maxWidth: 800)
            .frame(maxWidth: .infinity)
        }
        .background { FlockStyle.backdrop }
        .navigationTitle(bird.name)
        .task {
            if portrait.hasVoice, let url = try? archive.voiceURL(portrait) {
                player = AVPlayer(url: url)
            }
        }
        .onDisappear { player?.pause() }
    }
}

struct PortraitComparison: View {
    @Environment(\.dismiss) private var dismiss
    let bird: Bird
    let archive: FlockArchive
    @State private var thenID: UUID?
    @State private var nowID: UUID?
    @State private var split = 0.5

    private var first: Portrait? { bird.timeline.first { $0.id == thenID } ?? bird.timeline.first }
    private var latest: Portrait? { bird.timeline.first { $0.id == nowID } ?? bird.timeline.last }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 19) {
                    HStack(alignment: .top) {
                        datePicker(String(localized: "Then"), selection: $thenID, fallback: bird.timeline.first)
                        Spacer()
                        datePicker(String(localized: "Now"), selection: $nowID, fallback: bird.timeline.last)
                    }
                    comparisonFrame
                    Slider(value: $split, in: 0...1) { Text("Compare portraits") }
                        .tint(FlockStyle.amber)
                    Text("Drag the divider to compare.").font(.footnote).foregroundStyle(FlockStyle.muted)
                    if let first, let latest {
                        HStack(alignment: .top, spacing: 22) {
                            note(first, title: String(localized: "Then"))
                            note(latest, title: String(localized: "Now"))
                        }
                    }
                }
                .padding(20)
                .frame(maxWidth: 650)
                .frame(maxWidth: .infinity)
                .foregroundStyle(FlockStyle.paper)
            }
            .background { FlockStyle.backdrop }
            .navigationTitle("Then and now")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } } }
        }
    }

    private var comparisonFrame: some View {
        Color.clear.aspectRatio(1, contentMode: .fit)
            .overlay {
                GeometryReader { proxy in
                    let width = proxy.size.width
                    let height = proxy.size.height
                    let divider = width * split
                    ZStack(alignment: .leading) {
                        photo(latest, title: String(localized: "Now"))
                        photo(first, title: String(localized: "Then"))
                            .mask(alignment: .leading) { Rectangle().frame(width: divider) }
                        Rectangle().fill(FlockStyle.paper).frame(width: 2).position(x: divider, y: height / 2)
                        Image(systemName: "arrow.left.and.right")
                            .font(.caption.bold())
                            .padding(11)
                            .background(FlockStyle.paper, in: Circle())
                            .foregroundStyle(FlockStyle.ink)
                            .position(x: max(20, min(width - 20, divider)), y: height / 2)
                    }
                    .clipped()
                    .contentShape(Rectangle())
                    .gesture(DragGesture(minimumDistance: 0).onChanged {
                        split = min(1, max(0, $0.location.x / max(1, width)))
                    })
                }
            }
            .padding(8)
            .background(FlockStyle.paper)
            .accessibilityHidden(true)
    }

    private func photo(_ portrait: Portrait?, title: String) -> some View {
        PortraitImage(url: portrait.flatMap { try? archive.photoURL($0) }, label: title, fill: true)
    }

    private func datePicker(_ title: String, selection: Binding<UUID?>, fallback: Portrait?) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(title).font(FlockStyle.edgeType()).foregroundStyle(FlockStyle.muted)
            Picker(title, selection: Binding(
                get: { selection.wrappedValue ?? fallback?.id },
                set: { selection.wrappedValue = $0 }
            )) {
                ForEach(Array(bird.timeline.enumerated()), id: \.element.id) { index, item in
                    Text("\(index + 1) · \(BirdDay.label(item.day))").tag(Optional(item.id))
                }
            }
            .labelsHidden()
            .pickerStyle(.menu)
        }
    }

    private func note(_ portrait: Portrait, title: String) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(title).font(FlockStyle.edgeType()).foregroundStyle(FlockStyle.amber)
            Text(BirdDay.label(portrait.day)).font(FlockStyle.edgeType())
            if !portrait.caption.isEmpty { Text(portrait.caption).font(.footnote) }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

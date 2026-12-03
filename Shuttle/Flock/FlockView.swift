import SwiftUI

enum FlockStyle {
    static let lab = Color(red: 0.075, green: 0.056, blue: 0.046)
    static let surface = Color(red: 0.13, green: 0.097, blue: 0.078)
    static let paper = Color(red: 1.0, green: 0.93, blue: 0.80)
    static let ink = Color(red: 0.18, green: 0.12, blue: 0.09)
    static let amber = Color(red: 1.0, green: 0.68, blue: 0.44)
    static let muted = Color(red: 0.77, green: 0.67, blue: 0.58)

    static var backdrop: some View {
        RadialGradient(colors: [Color(red: 0.24, green: 0.105, blue: 0.077), lab],
                       center: .topTrailing, startRadius: 10, endRadius: 580)
            .ignoresSafeArea()
    }

    static func title(_ style: Font.TextStyle) -> Font {
        .system(style, design: .serif, weight: .semibold)
    }

    static func edgeType(_ style: Font.TextStyle = .caption2) -> Font {
        .system(style, design: .monospaced, weight: .semibold)
    }
}

struct FlockView: View {
    @ObservedObject var archive: FlockArchive
    let hasLegacyDiary: Bool
    let startFirstPortrait: Bool

    @State private var adding = false
    @State private var legacy = false
    @State private var comparison: Bird?
    @State private var path: [UUID] = []
    @State private var openEditor = false
    @State private var started = false
    @State private var newBirdID: UUID?

    #if DEBUG && targetEnvironment(simulator)
    @State private var challengePhoto: Data?
    private var reviewScreen: ReviewLaunch.CaptureScreen?
    private var reviewDiary: ShuttleStore?
    #endif

    init(archive: FlockArchive, hasLegacyDiary: Bool, startFirstPortrait: Bool) {
        self.archive = archive
        self.hasLegacyDiary = hasLegacyDiary
        self.startFirstPortrait = startFirstPortrait
    }

    #if DEBUG && targetEnvironment(simulator)
    init(
        archive: FlockArchive, startFirstPortrait: Bool, reviewScreen: ReviewLaunch.CaptureScreen?,
        challengePhoto: Data?, diary: ShuttleStore?
    ) {
        self.init(archive: archive, hasLegacyDiary: diary != nil, startFirstPortrait: startFirstPortrait)
        self.reviewScreen = reviewScreen
        reviewDiary = diary
        _challengePhoto = State(initialValue: challengePhoto)
        _legacy = State(initialValue: diary != nil)
        if let maple = archive.birds.first {
            switch reviewScreen {
            case .album, .referencePortrait:
                _path = State(initialValue: [maple.id])
            case .portraitDetail:
                _path = State(initialValue: [maple.id] + maple.timeline.suffix(1).map(\.id))
            case .comparison:
                _comparison = State(initialValue: maple)
            default:
                break
            }
        }
    }
    #endif

    private var featured: Bird? { archive.birds.first { !$0.portraits.isEmpty } ?? archive.birds.first }

    var body: some View {
        NavigationStack(path: $path) {
            ScrollView {
                VStack(alignment: .leading, spacing: 26) {
                    heading
                    if archive.loadFailed {
                        ContentUnavailableView {
                            Label("Albums unavailable", systemImage: "exclamationmark.triangle")
                        } actions: {
                            Button("Try again") { archive.reload() }
                        }
                    } else {
                        hero
                        if !archive.birds.isEmpty { profiles }
                    }
                    if hasLegacyDiary {
                        Button("Open archived diary") { legacy = true }
                            .font(.footnote)
                    }
                }
                .frame(maxWidth: 1000, alignment: .leading)
                .padding(.horizontal, 22)
                .padding(.vertical, 16)
                .frame(maxWidth: .infinity)
            }
            .background { FlockStyle.backdrop }
            .foregroundStyle(FlockStyle.paper)
            .navigationTitle("Flock")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar(.hidden, for: .navigationBar)
            .onChange(of: path) { _, value in
                if value.isEmpty {
                    openEditor = false
                    #if DEBUG && targetEnvironment(simulator)
                    challengePhoto = nil
                    #endif
                }
            }
            .navigationDestination(for: UUID.self) { id in
                destination(id)
            }
            .sheet(isPresented: $adding, onDismiss: openNewAlbum) {
                NewBirdView(archive: archive) { id in
                    if startFirstPortrait && path.isEmpty && openEditor { newBirdID = id }
                }
            }
            .task {
                guard startFirstPortrait, !started else { return }
                started = true
                openEditor = true
                if let featured { path = [featured.id] } else { adding = true }
            }
            .fullScreenCover(item: $comparison) { bird in PortraitComparison(bird: bird, archive: archive) }
            .fullScreenCover(isPresented: $legacy) {
                archivedDiary
                    .overlay(alignment: .topTrailing) {
                        Button("Close archive") { legacy = false }
                            .buttonStyle(.borderedProminent)
                            .padding()
                    }
            }
        }
        .tint(FlockStyle.amber)
        .preferredColorScheme(.dark)
    }

    @ViewBuilder
    private func destination(_ id: UUID) -> some View {
        if let bird = archive.birds.first(where: { $0.id == id }) {
            #if DEBUG && targetEnvironment(simulator)
            if let challengePhoto {
                BirdAlbumView(initialBird: bird, archive: archive, reviewChallengePhoto: challengePhoto)
            } else {
                BirdAlbumView(initialBird: bird, archive: archive, openEditorOnAppear: openEditor)
            }
            #else
            BirdAlbumView(initialBird: bird, archive: archive, openEditorOnAppear: openEditor)
            #endif
        } else {
            #if DEBUG && targetEnvironment(simulator)
            if reviewScreen == .portraitDetail,
               let bird = featured, let portrait = bird.portraits.first(where: { $0.id == id }) {
                PortraitDetail(bird: bird, portrait: portrait, archive: archive)
                    .toolbar(.visible, for: .navigationBar)
            }
            #endif
        }
    }

    @ViewBuilder
    private var archivedDiary: some View {
        #if DEBUG && targetEnvironment(simulator)
        if let reviewDiary {
            ContentView(reviewStore: reviewDiary)
        } else {
            ContentView()
        }
        #else
        ContentView()
        #endif
    }

    private func openNewAlbum() {
        if let newBirdID {
            path = [newBirdID]
            self.newBirdID = nil
        } else if path.isEmpty {
            openEditor = false
        }
    }

    private var heading: some View {
        VStack(alignment: .leading, spacing: 7) {
            Text(verbatim: AppIdentity.displayName).accessibilityIdentifier("app-display-name")
                .font(FlockStyle.title(.largeTitle))
                .accessibilityAddTraits(.isHeader)
            Text("One portrait a week, from chick to grown bird.")
                .font(.subheadline)
                .foregroundStyle(FlockStyle.muted)
        }
    }

    private var hero: some View {
        VStack(alignment: .leading, spacing: 12) {
            if let featured {
                Button { path = [featured.id] } label: {
                    HStack {
                        Text(featured.name).font(FlockStyle.title(.title2))
                        Spacer()
                        Label("Open album", systemImage: "arrow.right")
                            .font(FlockStyle.edgeType())
                            .labelStyle(.titleAndIcon)
                    }
                    .frame(minHeight: 44)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("featured-album")
            }
            PortraitPair(bird: featured, archive: archive)
            if let featured {
                ViewThatFits(in: .horizontal) {
                    HStack { heroActions(featured) }
                    VStack(alignment: .leading) { heroActions(featured) }
                }
            } else {
                Text("Your flock is empty").foregroundStyle(FlockStyle.muted)
            }
            if featured == nil {
                Button { adding = true } label: { Label("Add a bird", systemImage: "plus") }
                    .buttonStyle(LabButton(primary: true))
                    .disabled(archive.loadFailed)
            }
        }
    }

    @ViewBuilder
    private func heroActions(_ bird: Bird) -> some View {
        Button {
            openEditor = true
            path = [bird.id]
        } label: {
            Label("Add portrait", systemImage: "plus")
        }
        .buttonStyle(LabButton(primary: true))

        if bird.portraits.count > 1 {
            Button { comparison = bird } label: {
                Label("Then and now", systemImage: "rectangle.split.2x1")
            }
            .buttonStyle(LabButton())
        }
    }

    private var profiles: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Bird albums").font(FlockStyle.title(.title3)).accessibilityAddTraits(.isHeader)
                Spacer()
                Button { adding = true } label: { Label("Add a bird", systemImage: "plus") }
                    .buttonStyle(.plain)
                    .foregroundStyle(FlockStyle.amber)
            }
            ForEach(archive.birds) { bird in
                NavigationLink(value: bird.id) {
                    HStack(spacing: 12) {
                        PortraitImage(url: bird.timeline.last.flatMap { try? archive.photoURL($0) },
                                      label: bird.name, fill: true)
                            .frame(width: 47, height: 45)
                            .padding(3)
                            .background(FlockStyle.paper)
                            .accessibilityHidden(true)
                        Text(bird.name).font(FlockStyle.title(.headline))
                        Spacer()
                        Text("\(bird.portraits.count) portraits")
                            .font(FlockStyle.edgeType())
                            .foregroundStyle(FlockStyle.muted)
                        Image(systemName: "chevron.right").font(.caption2).foregroundStyle(FlockStyle.amber)
                    }
                    .padding(.vertical, 9)
                    .overlay(alignment: .top) { Rectangle().fill(FlockStyle.muted.opacity(0.25)).frame(height: 1) }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityElement(children: .combine)
            }
        }
    }
}

struct LabButton: ButtonStyle {
    var primary = false

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.subheadline.weight(.semibold))
            .multilineTextAlignment(.center)
            .foregroundStyle(primary ? FlockStyle.ink : FlockStyle.paper)
            .padding(.horizontal, 16)
            .frame(minHeight: 44)
            .background(primary ? FlockStyle.amber : FlockStyle.surface, in: RoundedRectangle(cornerRadius: 5))
            .overlay { RoundedRectangle(cornerRadius: 5).strokeBorder(FlockStyle.amber.opacity(primary ? 0 : 0.35)) }
            .opacity(configuration.isPressed ? 0.75 : 1)
    }
}

struct PortraitPair: View {
    @Environment(\.dynamicTypeSize) private var textSize
    let bird: Bird?
    let archive: FlockArchive

    var body: some View {
        let first = bird?.firstPortrait
        let now = bird.flatMap { $0.timeline.count > 1 ? $0.timeline.last : nil }
        let layout = textSize.isAccessibilitySize ? AnyLayout(VStackLayout(spacing: 12)) : AnyLayout(HStackLayout(alignment: .top, spacing: 8))
        layout {
            printView(String(localized: "First portrait"), portrait: first)
            printView(String(localized: "Now"), portrait: now)
        }
    }

    private func printView(_ title: String, portrait: Portrait?) -> some View {
        ContactPrint(
            heading: title, date: portrait.map { BirdDay.label($0.day) },
            url: portrait.flatMap { try? archive.photoURL($0) }, aspect: 0.84
        )
    }
}

struct ContactPrint: View {
    let heading: String
    let date: String?
    let url: URL?
    var aspect: CGFloat = 1.22

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(heading).font(FlockStyle.edgeType())
            Rectangle()
                .fill(FlockStyle.ink)
                .aspectRatio(aspect, contentMode: .fit)
                .overlay {
                    if let url {
                        PortraitImage(url: url, label: heading, fill: true)
                    } else {
                        FrameReticle()
                            .stroke(FlockStyle.amber.opacity(0.65), lineWidth: 1)
                            .padding(13)
                    }
                }
                .clipped()
                .accessibilityHidden(true)
            Text(date ?? String(localized: "Awaiting portrait"))
                .font(FlockStyle.edgeType())
                .frame(maxWidth: .infinity, alignment: .trailing)
        }
        .foregroundStyle(FlockStyle.ink)
        .padding(7)
        .background(FlockStyle.paper)
        .accessibilityElement(children: .combine)
    }
}

struct FrameReticle: Shape {
    func path(in rect: CGRect) -> Path {
        let leg = min(rect.width, rect.height) * 0.16
        var path = Path()
        for (x, y, dx, dy) in [(rect.minX, rect.minY, 1.0, 1.0), (rect.maxX, rect.minY, -1.0, 1.0),
                                (rect.minX, rect.maxY, 1.0, -1.0), (rect.maxX, rect.maxY, -1.0, -1.0)] {
            path.move(to: CGPoint(x: x, y: y + dy * leg))
            path.addLine(to: CGPoint(x: x, y: y))
            path.addLine(to: CGPoint(x: x + dx * leg, y: y))
        }
        return path
    }
}

private struct NewBirdView: View {
    @Environment(\.dismiss) private var dismiss
    let archive: FlockArchive
    let created: (UUID) -> Void
    @State private var name = ""
    @State private var start = Date()
    @State private var failed = false

    var body: some View {
        NavigationStack {
            Form {
                TextField("Bird’s name", text: $name)
                    .textInputAutocapitalization(.words)
                Section {
                    DatePicker("First week starts", selection: $start, in: ...Date(), displayedComponents: .date)
                } footer: {
                    Text("Choose the date of the first portrait or an earlier date. Each season tracks 13 consecutive weeks from this start.")
                }
            }
            .environment(\.calendar, BirdDay.localCalendar)
            .navigationTitle("New bird")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Create") {
                        do {
                            let bird = try archive.addBird(name: name, firstDay: BirdDay.key(start))
                            created(bird.id)
                            dismiss()
                        } catch { failed = true }
                    }
                    .disabled(name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
            .alert("Couldn’t save the bird", isPresented: $failed) { Button("OK", role: .cancel) {} }
        }
    }
}

struct FlockIntroduction: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var page = 0
    @State private var position = 0.0
    #if DEBUG && targetEnvironment(simulator)
    @State private var reviewPanelTop: CGFloat?
    private var isReview = false
    #endif
    let finish: (Bool) -> Void

    init(finish: @escaping (Bool) -> Void) {
        self.finish = finish
    }

    #if DEBUG && targetEnvironment(simulator)
    init(reviewPage: Int, finish: @escaping (Bool) -> Void) {
        self.init(finish: finish)
        isReview = true
        _page = State(initialValue: reviewPage)
        _position = State(initialValue: Double(reviewPage))
    }
    #endif

    private let titles: [LocalizedStringKey] = [
        "Every bird starts small", "Keep the same angle", "See how they grow"
    ]
    private let copy: [LocalizedStringKey] = [
        "Start an album with one portrait of your bird.",
        "Line up the previous portrait when you take the next one.",
        "Slide between two prints to see what changed."
    ]

    var body: some View {
        GeometryReader { proxy in
            let landscape = proxy.size.width > proxy.size.height * 1.35
            plate(in: proxy)
                .ignoresSafeArea()
                .accessibilityHidden(true)

            VStack(spacing: 0) {
                HStack {
                    Text(verbatim: AppIdentity.displayName).accessibilityIdentifier("app-display-name").font(FlockStyle.edgeType())
                    Spacer()
                    Button("Skip") { finish(false) }
                        .buttonStyle(LabButton())
                        .accessibilityIdentifier("intro-skip")
                }
                Spacer()
                VStack(alignment: .leading, spacing: 11) {
                    Text(titles[page])
                        .font(FlockStyle.title(.largeTitle))
                        .accessibilityAddTraits(.isHeader)
                        .accessibilityIdentifier("intro-title")
                    Text(copy[page])
                        .font(.body)
                        .foregroundStyle(FlockStyle.muted)
                        .fixedSize(horizontal: false, vertical: true)
                    HStack(spacing: 9) {
                        ForEach(titles.indices, id: \.self) { index in
                            Button { go(index) } label: {
                                Capsule().fill(index == page ? FlockStyle.amber : FlockStyle.muted.opacity(0.45))
                                    .frame(width: index == page ? 22 : 9, height: 5)
                                    .frame(minWidth: 29, minHeight: 34)
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel("Page \(index + 1)")
                            .accessibilityAddTraits(index == page ? .isSelected : [])
                        }
                    }
                    HStack {
                        if page > 0 {
                            Button("Back") { go(page - 1) }.buttonStyle(LabButton())
                        }
                        Spacer()
                        Button {
                            if page == 2 { finish(true) } else { go(page + 1) }
                        } label: {
                            Text(page == 2 ? LocalizedStringKey("Choose first photo") : LocalizedStringKey("Next"))
                        }
                        .buttonStyle(LabButton(primary: true))
                        .accessibilityIdentifier("intro-next")
                    }
                }
                .frame(maxWidth: landscape ? proxy.size.width * 0.47 : 550, alignment: .leading)
                .padding(20)
                .background(FlockStyle.lab.opacity(0.94), in: RoundedRectangle(cornerRadius: 10))
                .frame(maxWidth: .infinity, alignment: landscape ? .trailing : .center)
                #if DEBUG && targetEnvironment(simulator)
                .onGeometryChange(for: CGFloat?.self) { [isReview] panel in
                    isReview ? panel.frame(in: .global).minY : nil
                } action: { reviewPanelTop = $0 }
                #endif
            }
            .padding(.horizontal, 22)
            .padding(.bottom, 14)
            .foregroundStyle(FlockStyle.paper)
            .frame(width: proxy.size.width, height: proxy.size.height)
            .contentShape(Rectangle())
            .simultaneousGesture(DragGesture(minimumDistance: 14)
                .onChanged { value in
                    guard !reduceMotion else { return }
                    position = min(2, max(0, Double(page) - value.translation.width / pageDistance(proxy.size.width)))
                }
                .onEnded { value in
                    let movement = -value.predictedEndTranslation.width / pageDistance(proxy.size.width)
                    go(page + (movement > 0.31 ? 1 : movement < -0.31 ? -1 : 0))
                })
        }
        .preferredColorScheme(.dark)
    }

    private func plate(in proxy: GeometryProxy) -> IntroPlate {
        #if DEBUG && targetEnvironment(simulator)
        if isReview, page == 2, let reviewPanelTop {
            // The full-bleed canvas starts above the safe-area layout.
            let canvasPanelTop = reviewPanelTop - proxy.frame(in: .global).minY + proxy.safeAreaInsets.top
            return IntroPlate(progress: position, reviewPanelTop: canvasPanelTop)
        }
        #endif
        return IntroPlate(progress: position)
    }

    private func pageDistance(_ width: CGFloat) -> CGFloat { min(max(200, width * 0.76), 490) }

    private func go(_ index: Int) {
        let target = max(0, min(2, index))
        page = target
        withAnimation(reduceMotion ? nil : .easeOut(duration: 0.32)) {
            position = Double(target)
        }
    }
}

private struct IntroPlate: View, Animatable {
    nonisolated var progress: Double
    #if DEBUG && targetEnvironment(simulator)
    var reviewPanelTop: CGFloat?
    #endif
    nonisolated var animatableData: Double {
        get { progress }
        set { progress = newValue }
    }

    private let colors: [(Double, Double, Double)] = [
        (0.50, 0.21, 0.12), (0.13, 0.34, 0.28), (0.29, 0.18, 0.45)
    ]

    var body: some View {
        Canvas { context, size in
            let p = min(2, max(0, progress))
            let morph = min(1, p)
            let separation = max(0, p - 1)
            let palette = color(at: p)
            let landscape = size.width > size.height * 1.35
            let defaultCentreY = size.height * (landscape ? 0.53 : 0.40)
            let width = min(size.width * 0.61, size.height * 0.47, 370)
            let height = width * (1.24 - 0.29 * morph)
            let plate = CGSize(width: width * (1 - 0.27 * separation), height: height * (1 - 0.16 * separation))
            let backOffset = width * 0.11 * separation
            let backRotation = Angle.degrees(12 * separation)
            #if DEBUG && targetEnvironment(simulator)
            var centreY = defaultCentreY
            if !landscape, let reviewPanelTop {
                let backLowerEdge = backOffset
                    + (plate.width * sin(backRotation.radians) + plate.height * cos(backRotation.radians)) / 2
                centreY = min(centreY, reviewPanelTop - backLowerEdge - 12)
            }
            #else
            let centreY = defaultCentreY
            #endif
            let centre = CGPoint(x: size.width * (landscape ? 0.26 : 0.5), y: centreY)
            let washRect = Path(CGRect(origin: .zero, size: size))
            context.fill(washRect, with: .radialGradient(
                Gradient(colors: [palette, FlockStyle.lab]), center: centre,
                startRadius: 5, endRadius: max(size.width, size.height) * 0.64
            ))
            for index in 0..<18 {
                let angle = Double(index) * Double.pi / 9 + p * 0.09
                let inner = width * (0.67 + 0.06 * separation)
                let outer = inner + Double(index % 3 + 1) * 8
                var ray = Path()
                ray.move(to: CGPoint(x: centre.x + cos(angle) * inner, y: centre.y + sin(angle) * inner))
                ray.addLine(to: CGPoint(x: centre.x + cos(angle) * outer, y: centre.y + sin(angle) * outer))
                context.stroke(ray, with: .color(FlockStyle.paper.opacity(0.25)), lineWidth: 1)
            }

            var back = context
            back.translateBy(x: centre.x + width * 0.32 * separation, y: centre.y + backOffset)
            back.rotate(by: backRotation)
            back.opacity = separation
            drawPrint(in: back, size: plate, morph: 1, palette: palette, second: true)

            var front = context
            front.translateBy(x: centre.x - width * 0.23 * separation, y: centre.y - width * 0.05 * separation)
            front.rotate(by: .degrees(-7 + 7 * morph - 10 * separation))
            drawPrint(in: front, size: plate, morph: morph, palette: palette, second: false)
        }
    }

    private func drawPrint(in context: GraphicsContext, size: CGSize, morph: Double, palette: Color, second: Bool) {
        let outline = contour(size: size, morph: morph)
        context.fill(outline, with: .color(FlockStyle.paper))
        var image = context
        let imageSize = CGSize(width: size.width * 0.90, height: size.height * 0.86)
        image.clip(to: contour(size: imageSize, morph: morph))
        let bounds = CGRect(x: -size.width, y: -size.height, width: 2 * size.width, height: 2 * size.height)
        image.fill(Path(bounds), with: .linearGradient(
            Gradient(colors: [palette, FlockStyle.ink]), startPoint: CGPoint(x: 0, y: -size.height / 2),
            endPoint: CGPoint(x: 0, y: size.height / 2)
        ))

        let k = size.width
        let sun = Path(ellipseIn: CGRect(x: -k * 0.31, y: -k * 0.28, width: k * 0.27, height: k * 0.27))
        image.fill(sun, with: .color(FlockStyle.amber.opacity(0.8)))
        var land = Path()
        land.move(to: CGPoint(x: -k, y: k * 0.30))
        land.addQuadCurve(to: CGPoint(x: k, y: k * 0.34), control: CGPoint(x: -k * 0.07, y: -k * 0.05))
        land.addLine(to: CGPoint(x: k, y: k))
        land.addLine(to: CGPoint(x: -k, y: k))
        land.closeSubpath()
        image.fill(land, with: .color(FlockStyle.ink.opacity(0.77)))
        drawBird(in: image, scale: k * (second ? 1.18 : 0.90), grown: second)

        var seam = Path()
        seam.move(to: CGPoint(x: -k * 0.36, y: 0))
        for index in 1...8 {
            seam.addLine(to: CGPoint(x: -k * 0.36 + Double(index) * k * 0.09,
                                     y: Double(index % 2 == 0 ? 1 : -1) * k * 0.055))
        }
        image.stroke(seam, with: .color(FlockStyle.paper.opacity(1 - morph)), lineWidth: 1.5)
    }

    private func drawBird(in context: GraphicsContext, scale: Double, grown: Bool) {
        let body = Path(ellipseIn: CGRect(x: -scale * 0.28, y: -scale * 0.04, width: scale * 0.45, height: scale * 0.25))
        let head = Path(ellipseIn: CGRect(x: scale * 0.09, y: -scale * 0.18, width: scale * 0.18, height: scale * 0.18))
        let color = grown ? FlockStyle.paper : FlockStyle.amber
        context.fill(body, with: .color(color))
        context.fill(head, with: .color(color))
        var beak = Path()
        beak.move(to: CGPoint(x: scale * 0.24, y: -scale * 0.12))
        beak.addLine(to: CGPoint(x: scale * 0.34, y: -scale * 0.08))
        beak.addLine(to: CGPoint(x: scale * 0.24, y: -scale * 0.065))
        beak.closeSubpath()
        context.fill(beak, with: .color(FlockStyle.amber))
        context.fill(Path(ellipseIn: CGRect(x: scale * 0.20, y: -scale * 0.13, width: scale * 0.021, height: scale * 0.021)),
                     with: .color(FlockStyle.ink))
        if grown {
            context.fill(Path(ellipseIn: CGRect(x: scale * 0.12, y: -scale * 0.215, width: scale * 0.13, height: scale * 0.072)),
                         with: .color(.red.opacity(0.85)))
        }
    }

    private func contour(size: CGSize, morph: Double) -> Path {
        var path = Path()
        let exponent = 2 / (2 + 11 * morph)
        for index in 0...128 {
            let angle = Double(index) * 2 * Double.pi / 128
            let x = cos(angle)
            let y = sin(angle)
            let taper = 1 + y * 0.22 * (1 - morph)
            let point = CGPoint(
                x: (x < 0 ? -1 : 1) * pow(abs(x), exponent) * size.width * taper / 2,
                y: (y < 0 ? -1 : 1) * pow(abs(y), exponent) * size.height / 2)
            if index == 0 { path.move(to: point) } else { path.addLine(to: point) }
        }
        path.closeSubpath()
        return path
    }

    private func color(at progress: Double) -> Color {
        let index = min(1, Int(progress))
        let t = progress - Double(index)
        let a = colors[index]
        let b = colors[index + 1]
        return Color(red: a.0 + (b.0 - a.0) * t, green: a.1 + (b.1 - a.1) * t, blue: a.2 + (b.2 - a.2) * t)
    }
}

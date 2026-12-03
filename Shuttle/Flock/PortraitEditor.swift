import PhotosUI
import SwiftUI

struct PortraitEditor: View {
    @Environment(\.dismiss) private var dismiss
    @StateObject private var recorder = VoiceRecorderController()
    let bird: Bird
    let archive: FlockArchive
    let challenge: Bool

    @State private var date = Date()
    @State private var caption = ""
    @State private var selectedAsset: PhotosPickerItem?
    @State private var photo: Data?
    @State private var processingPhoto = false
    @State private var showingCamera = false
    @State private var angleMatched = false
    @State private var opacity = 0.4
    @State private var promptOffset = 0
    @State private var error: String?

    init(bird: Bird, archive: FlockArchive, challenge: Bool) {
        self.bird = bird
        self.archive = archive
        self.challenge = challenge
    }

    #if DEBUG && targetEnvironment(simulator)
    init(bird: Bird, archive: FlockArchive, reviewPhoto: Data) {
        self.init(bird: bird, archive: archive, challenge: true)
        _photo = State(initialValue: reviewPhoto)
        _caption = State(initialValue: "The wing feathers are more defined")
        _angleMatched = State(initialValue: true)
    }
    #endif

    private var day: Int { BirdDay.key(date) }
    private var week: Int { bird.week(on: day) }
    private var firstAllowedDay: Int { challenge ? bird.startOfWeek(bird.week(on: BirdDay.today)) : bird.firstDay }
    private var reference: Portrait? { challenge ? bird.firstPortrait : bird.previousPortrait(on: day) }
    private var referenceURL: URL? { reference.flatMap { try? archive.photoURL($0) } }

    private var canTakePhoto: Bool {
        #if DEBUG && targetEnvironment(simulator)
        guard ReviewLaunch.captureKey == nil else { return false }
        #endif
        return UIImagePickerController.isSourceTypeAvailable(.camera)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 22) {
                    VStack(alignment: .leading, spacing: 10) {
                        HStack(alignment: .firstTextBaseline) {
                            Text(bird.name).font(FlockStyle.title(.title))
                            Spacer()
                            Text(BirdDay.label(day)).font(FlockStyle.edgeType())
                        }
                        photoPreview
                            .padding(7)
                            .background(FlockStyle.paper)
                        if let reference {
                            HStack {
                                Text(challenge ? "First portrait" : "Previous portrait")
                                Spacer()
                                Text(BirdDay.label(reference.day))
                            }
                            .font(FlockStyle.edgeType())
                            .foregroundStyle(FlockStyle.muted)
                            Slider(value: $opacity, in: 0...0.8) {
                                Text(challenge ? "First portrait opacity" : "Previous portrait opacity")
                            }
                            if challenge, photo != nil {
                                Toggle("I matched the first portrait’s angle", isOn: $angleMatched)
                            }
                        }
                    }

                    HStack(alignment: .top, spacing: 10) {
                        PhotosPicker(selection: $selectedAsset, matching: .images, preferredItemEncoding: .current) {
                            Label("Choose from Photo Library", systemImage: "photo.on.rectangle")
                        }
                        .buttonStyle(LabButton(primary: true))
                        if canTakePhoto {
                            Button { showingCamera = true } label: { Label("Take photo", systemImage: "camera") }
                                .buttonStyle(LabButton())
                        }
                    }
                    if processingPhoto { ProgressView("Preparing photo…") }

                    VStack(alignment: .leading, spacing: 12) {
                        Text("Observation").font(FlockStyle.title(.title2)).accessibilityAddTraits(.isHeader)
                        DatePicker("Portrait date", selection: $date, in: BirdDay.date(firstAllowedDay)...Date(), displayedComponents: .date)
                        TextField("What changed?", text: $caption, axis: .vertical)
                            .lineLimit(2...5)
                            .padding(10)
                            .background(FlockStyle.surface)
                            .onChange(of: caption) { _, value in
                                caption = String(value.split(separator: "\n", maxSplits: 5, omittingEmptySubsequences: false)
                                    .map(String.init).prefix(5).joined(separator: "\n").prefix(280))
                            }
                        Text(PortraitPrompts.observations[(week + promptOffset) % PortraitPrompts.observations.count].text)
                            .font(.subheadline)
                            .foregroundStyle(FlockStyle.muted)
                        Button("Another observation prompt") { promptOffset = (promptOffset + 1) % PortraitPrompts.observations.count }
                            .font(.subheadline)
                        Button {
                            Task { await recorder.toggle() }
                        } label: {
                            Label(recorder.isRecording ? "Stop recording" : "Record voice note", systemImage: recorder.isRecording ? "stop.circle" : "mic")
                        }
                        .buttonStyle(LabButton())
                        if recorder.pendingFile != nil, !recorder.isRecording {
                            Button("Remove voice note", role: .destructive) { recorder.discard() }
                        }
                        if let failure = recorder.failure { Text(failure).foregroundStyle(FlockStyle.muted) }
                    }
                    .padding(.top, 9)
                }
                .padding(20)
                .foregroundStyle(FlockStyle.paper)
                .frame(maxWidth: 650)
                .frame(maxWidth: .infinity)
            }
            .background { FlockStyle.backdrop }
            .environment(\.calendar, BirdDay.localCalendar)
            .interactiveDismissDisabled(recorder.pendingFile != nil || recorder.isRecording)
            .navigationTitle(challenge ? "Repeat the first portrait" : "New portrait")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { recorder.discard(); dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save", action: save)
                        .disabled(photo == nil || processingPhoto || recorder.isRecording || (challenge && !angleMatched))
                }
            }
            .fullScreenCover(isPresented: $showingCamera) {
                ReferenceCamera(reference: referenceURL.flatMap { PortraitMedia.thumbnail($0) }, opacity: opacity) { data in
                    showingCamera = false
                    guard let data else { return }
                    selectedAsset = nil
                    photo = data
                    angleMatched = false
                }
                .ignoresSafeArea()
            }
            .task(id: selectedAsset) {
                guard let selectedAsset else { processingPhoto = false; return }
                processingPhoto = true
                defer { if !Task.isCancelled { processingPhoto = false } }
                do {
                    guard let data = try await selectedAsset.loadTransferable(type: Data.self),
                          let prepared = await Task.detached(priority: .userInitiated, operation: { PortraitMedia.prepare(data) }).value else {
                        if !Task.isCancelled { error = String(localized: "Couldn’t open this photo. Choose another image.") }
                        return
                    }
                    guard !Task.isCancelled else { return }
                    photo = prepared
                    angleMatched = false
                } catch {
                    if !Task.isCancelled { self.error = String(localized: "Couldn’t open this photo. Choose another image.") }
                }
            }

            .alert("Portrait", isPresented: Binding(get: { error != nil }, set: { if !$0 { error = nil } })) {
                Button("OK", role: .cancel) {}
            } message: { Text(error ?? "") }
        }
    }

    private var photoPreview: some View {
        Color.clear.aspectRatio(1.13, contentMode: .fit)
            .overlay {
                ZStack {
                    FlockStyle.ink
                    if let photo, let image = UIImage(data: photo) {
                        Image(uiImage: image).resizable().scaledToFit()
                        if let referenceURL {
                            PortraitImage(url: referenceURL, label: String(localized: "Reference portrait"), showsPlaceholder: false)
                                .opacity(opacity)
                                .accessibilityHidden(true)
                        }
                    } else if let referenceURL {
                        PortraitImage(url: referenceURL, label: String(localized: "Reference portrait"), showsPlaceholder: false)
                            .opacity(0.7)
                    } else {
                        Image(systemName: "camera").font(.title2).foregroundStyle(FlockStyle.muted)
                    }
                    FrameReticle()
                        .stroke(FlockStyle.amber, lineWidth: 1)
                        .padding(12)
                        .accessibilityHidden(true)
                }
            }
            .clipped()
            .accessibilityLabel(photo == nil ? "Portrait preview" : "Selected portrait preview")
    }

    private func save() {
        guard let photo else { return }
        do {
            try archive.addPortrait(to: bird.id, day: day, caption: caption, photo: photo, voice: recorder.pendingFile, challenge: challenge)
            recorder.discard()
            dismiss()
        } catch {
            self.error = String(localized: "Couldn’t save this portrait. Your photo and observation are still here.")
        }
    }
}

private struct ReferenceCamera: UIViewControllerRepresentable {
    let reference: UIImage?
    let opacity: Double
    let finish: (Data?) -> Void

    func makeCoordinator() -> Coordinator { Coordinator(finish: finish) }

    func makeUIViewController(context: Context) -> UIImagePickerController {
        let picker = UIImagePickerController()
        picker.sourceType = .camera
        picker.delegate = context.coordinator
        if let reference, opacity > 0 {
            let frame = picker.view.bounds
            let overlay = UIView(frame: frame)
            overlay.autoresizingMask = [.flexibleWidth, .flexibleHeight]
            overlay.isUserInteractionEnabled = false

            let guide = UIImageView(image: reference)
            guide.contentMode = .scaleAspectFit
            guide.alpha = opacity
            guide.translatesAutoresizingMaskIntoConstraints = false
            overlay.addSubview(guide)
            NSLayoutConstraint.activate([
                guide.centerXAnchor.constraint(equalTo: overlay.centerXAnchor),
                guide.centerYAnchor.constraint(equalTo: overlay.centerYAnchor),
                guide.widthAnchor.constraint(equalTo: overlay.widthAnchor, multiplier: 0.96),
                guide.heightAnchor.constraint(equalTo: overlay.heightAnchor, multiplier: 0.65)
            ])
            picker.cameraOverlayView = overlay
        }
        return picker
    }

    func updateUIViewController(_ controller: UIImagePickerController, context: Context) {}

    final class Coordinator: NSObject, UINavigationControllerDelegate, UIImagePickerControllerDelegate {
        let finish: (Data?) -> Void

        init(finish: @escaping (Data?) -> Void) { self.finish = finish }

        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) { finish(nil) }

        func imagePickerController(_ picker: UIImagePickerController, didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]) {
            guard let image = info[.originalImage] as? UIImage,
                  let original = image.jpegData(compressionQuality: 0.92) else {
                finish(nil)
                return
            }
            finish(PortraitMedia.prepare(original))
        }
    }
}

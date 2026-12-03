import AVFoundation
import SwiftUI

/// Two-column replay of photos and voice notes seated on passes.
struct GallerySheetView: View {
    @ObservedObject var store: ShuttleStore
    @Environment(\.dismiss) private var dismiss
    @State private var player: AVAudioPlayer?
    @State private var playError: String?

    private let columns = [
        GridItem(.flexible(), spacing: ShuttleChrome.steps(2)),
        GridItem(.flexible(), spacing: ShuttleChrome.steps(2))
    ]

    var body: some View {
        NavigationStack {
            Group {
                if let message = store.bootMessage, media.isEmpty {
                    messagePage(title: String(localized: "Gallery did not load."), body: message, retry: true)
                } else if media.isEmpty {
                    messagePage(
                        title: String(localized: "No seated media yet."),
                        body: String(localized: "Seat a day with a photo or a voice note. It stays on this device and shows up here."),
                        retry: false
                    )
                } else {
                    ScrollView {
                        if let playError {
                            Text(playError)
                                .font(ShuttleChrome.font(.body))
                                .foregroundStyle(DesignTokens.ink)
                                .padding(.horizontal, ShuttleChrome.steps(2))
                        }
                        LazyVGrid(columns: columns, spacing: ShuttleChrome.steps(2)) {
                            ForEach(media) { item in
                                cell(item)
                            }
                        }
                        .padding(ShuttleChrome.steps(2))
                    }
                }
            }
            .background(DesignTokens.bg)
            .navigationTitle("Gallery")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Close") { dismiss() }
                        .frame(minHeight: 44)
                }
            }
        }
    }

    private var media: [ThreadMark] {
        store.archive.marks.filter { $0.kind == .pass && ($0.photoFile != nil || $0.voiceFile != nil) }
    }

    private func cell(_ mark: ThreadMark) -> some View {
        VStack(alignment: .leading, spacing: ShuttleChrome.steps(1)) {
            if let name = mark.photoFile, let image = load(name) {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
                    .frame(height: 140)
                    .frame(maxWidth: .infinity)
                    .clipped()
                    .clipShape(RoundedRectangle(cornerRadius: ShuttleChrome.chipRadius, style: .continuous))
                    .accessibilityLabel(mark.caption.isEmpty ? "Seated photo" : mark.caption)
            } else if mark.voiceFile != nil {
                Image(systemName: "waveform")
                    .font(.title2)
                    .frame(maxWidth: .infinity, minHeight: 140)
                    .foregroundStyle(DesignTokens.accent)
                    .accessibilityHidden(true)
            }
            Text(ShuttleFormat.dayStamp(mark.dayKey))
                .font(ShuttleChrome.font(.caption))
                .foregroundStyle(DesignTokens.muted)
            if let voice = mark.voiceFile {
                Button(store.archive.voicePlaybackEnabled ? "Play voice" : "Voice muted") {
                    play(voice)
                }
                .buttonStyle(ShuttleButtonStyle(role: .ghost))
                .disabled(!store.archive.voicePlaybackEnabled)
            }
        }
        .padding(ShuttleChrome.steps(1))
        .shuttleCard()
    }

    private func messagePage(title: String, body: String, retry: Bool) -> some View {
        VStack(alignment: .leading, spacing: ShuttleChrome.steps(2)) {
            Image("shu_BareLoomCutout")
                .resizable()
                .scaledToFit()
                .frame(maxHeight: 200)
                .accessibilityHidden(true)
            Text(title)
                .font(ShuttleChrome.font(.title))
                .foregroundStyle(DesignTokens.ink)
                .fixedSize(horizontal: false, vertical: true)
            Text(body)
                .font(ShuttleChrome.font(.body))
                .foregroundStyle(DesignTokens.ink)
                .fixedSize(horizontal: false, vertical: true)
            if retry {
                Button("Retry") { Task { await store.retryLoad() } }
                    .buttonStyle(ShuttleButtonStyle(role: .primary))
            } else {
                Button("Close") { dismiss() }
                    .buttonStyle(ShuttleButtonStyle(role: .primary))
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .padding(ShuttleChrome.steps(2))
    }

    private func load(_ name: String) -> UIImage? {
        guard let url = try? PassMediaStore.fileURL(name) else { return nil }
        guard let data = try? Data(contentsOf: url) else { return nil }
        return UIImage(data: data)
    }

    private func play(_ name: String) {
        guard store.archive.voicePlaybackEnabled else { return }
        do {
            let url = try PassMediaStore.fileURL(name)
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.playback)
            try session.setActive(true)
            let next = try AVAudioPlayer(contentsOf: url)
            next.play()
            player = next
            playError = nil
        } catch {
            playError = "That voice note would not play. It may have been removed."
        }
    }
}

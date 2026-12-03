import PhotosUI
import SwiftUI
import UIKit
import UniformTypeIdentifiers

struct ShuttlePhotoPayload: Transferable {
    let data: Data

    static var transferRepresentation: some TransferRepresentation {
        DataRepresentation(importedContentType: .image) { data in
            ShuttlePhotoPayload(data: data)
        }
    }
}

/// Bottom studio tray. Shed and Pass stay fused to the hub.
struct StudioTrayView: View {
    @ObservedObject var store: ShuttleStore
    @ObservedObject var voice: VoiceRecorderController
    @Binding var caption: String
    var focused: FocusState<Bool>.Binding
    var onPassed: () -> Void

    @State private var pickerItem: PhotosPickerItem?

    var body: some View {
        VStack(alignment: .leading, spacing: ShuttleChrome.steps(1)) {
            Text("STUDIO")
                .font(ShuttleChrome.font(.micro))
                .tracking(1.1)
                .foregroundStyle(DesignTokens.muted)
            ShedComposerBar(caption: $caption, focused: focused)
            HStack(spacing: ShuttleChrome.steps(1)) {
                let photoTitle = store.pendingPhoto == nil ? String(localized: "Photo") : String(localized: "Photo ready")
                let voiceTitle = voice.isRecording ? String(localized: "Stop") : (store.pendingVoice == nil ? String(localized: "Voice") : String(localized: "Voice ready"))
                PhotosPicker(selection: $pickerItem, matching: .images) {
                    ShuttleChip(title: photoTitle, systemImage: "photo")
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Choose a photo")

                Button {
                    Task { @MainActor in await voice.toggle() }
                } label: {
                    ShuttleChip(title: voiceTitle, systemImage: "waveform")
                }
                .buttonStyle(.plain)
                .accessibilityLabel(voice.isRecording ? "Stop recording" : "Record a voice note")

                if voice.denied {
                    Button("Open Settings") {
                        if let url = URL(string: UIApplication.openSettingsURLString) {
                            UIApplication.shared.open(url)
                        }
                    }
                    .font(ShuttleChrome.font(.caption))
                    .frame(minHeight: 44)
                    .foregroundStyle(DesignTokens.ink)
                }
            }
            if store.isImporting {
                ProgressView()
                    .tint(DesignTokens.accent)
                    .accessibilityLabel("Saving photo")
            }
            if let mediaMessage = store.mediaMessage {
                Text(mediaMessage)
                    .font(ShuttleChrome.font(.body))
                    .foregroundStyle(DesignTokens.ink)
                    .fixedSize(horizontal: false, vertical: true)
            }
            if let refusal = store.refusalMessage {
                Text(refusal)
                    .font(ShuttleChrome.font(.body))
                    .foregroundStyle(DesignTokens.ink)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Button(store.phase == .open ? "Seat today" : "Open today") {
                focused.wrappedValue = false
                if store.phase == .open {
                    store.pass()
                    onPassed()
                } else {
                    store.shed(caption: caption)
                    if store.phase == .open {
                        caption = ""
                    }
                }
            }
            .buttonStyle(ShuttleButtonStyle(role: .primary))
            .disabled(store.isImporting || (store.phase != .open && caption.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty))
            .accessibilityHint(store.phase == .open ? "Files this day on the timeline" : "Opens today")

            HStack(spacing: ShuttleChrome.steps(1)) {
                if store.phase != .open {
                    Button("Seat today") {
                        store.pass()
                    }
                    .buttonStyle(ShuttleButtonStyle(role: .ghost))
                    .accessibilityHint("Seating needs an open day")
                }
                Button("Undo last") {
                    store.peel()
                }
                .buttonStyle(ShuttleButtonStyle(role: .destructive))
                .accessibilityLabel("Undo the latest filing")
            }
        }
        .padding(ShuttleChrome.steps(2))
        .shuttleCard()
        .overlay {
            RoundedRectangle(cornerRadius: ShuttleChrome.cardRadius, style: .continuous)
                .stroke(DesignTokens.ink.opacity(0.35), lineWidth: 1)
        }
        .onChange(of: pickerItem) { _, item in
            guard let item else { return }
            Task { @MainActor in
                if let payload = try? await item.loadTransferable(type: ShuttlePhotoPayload.self) {
                    await store.attachPhoto(payload.data)
                } else {
                    store.mediaMessage = String(localized: "The photo did not load. Try another image.")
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
}

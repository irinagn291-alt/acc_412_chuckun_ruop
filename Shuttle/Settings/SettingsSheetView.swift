import SwiftUI

/// Preferences, storage, reset, and the contact link.
struct SettingsSheetView: View {
    @ObservedObject var store: ShuttleStore
    @Environment(\.dismiss) private var dismiss
    @State private var confirmReset = false

    var body: some View {
        NavigationStack {
            Form {
                Section("This diary") {
                    Toggle("Haptics when a pass seats", isOn: Binding(
                        get: { store.archive.hapticsEnabled },
                        set: { store.setHaptics($0) }
                    ))
                    Toggle("Play voice notes", isOn: Binding(
                        get: { store.archive.voicePlaybackEnabled },
                        set: { store.setVoicePlayback($0) }
                    ))
                    LabeledContent("On device") {
                        Text(ShuttleFormat.bytes(store.footprint))
                    }
                }
                Section("Guide") {
                    Button("Show the introduction again") {
                        store.replayOnboarding()
                        dismiss()
                    }
                    .frame(minHeight: 44)
                }
                Section("Support") {
                    LabeledContent("App", value: AppIdentity.displayName)
                    if let contact = URL(string: "https://shuttle-shed.pro/contact-us") {
                        Link(destination: contact) {
                            Text("Contact")
                        }
                    }
                    if let support = URL(string: "https://shuttle-shed.pro/support") {
                        Link(destination: support) {
                            Text("Support")
                        }
                    }
                }
                Section {
                    Button("Reset this diary") { confirmReset = true }
                        .foregroundStyle(DesignTokens.ink)
                        .frame(minHeight: 44)
                } footer: {
                    Text("Reset removes every line, photo, and voice note from this device.")
                }
                if let message = store.bootMessage {
                    Section("Diary file") {
                        Text(message)
                        Button("Retry") { Task { await store.retryLoad() } }
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .background(DesignTokens.bg)
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Close") { dismiss() }
                        .frame(minHeight: 44)
                }
            }
            .confirmationDialog(
                "Reset this diary?",
                isPresented: $confirmReset,
                titleVisibility: .visible
            ) {
                Button("Reset this diary", role: .destructive) {
                    Task { await store.resetAllData() }
                }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("Every caption, photo, and voice note on this device will be deleted.")
            }
        }
        .tint(DesignTokens.accent)
    }
}

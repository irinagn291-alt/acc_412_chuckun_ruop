import SwiftUI

/// Caption field for the shed. Lives on the studio tray, not on its own screen.
struct ShedComposerBar: View {
    @Binding var caption: String
    var focused: FocusState<Bool>.Binding

    var body: some View {
        TextField("Line for today", text: $caption, axis: .vertical)
            .lineLimit(2...6)
            .font(ShuttleChrome.font(.body))
            .foregroundStyle(DesignTokens.ink)
            .focused(focused)
            .padding(ShuttleChrome.steps(2))
            .frame(minHeight: 44)
            .background(DesignTokens.ink.opacity(0.08), in: RoundedRectangle(cornerRadius: ShuttleChrome.chipRadius, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: ShuttleChrome.chipRadius, style: .continuous)
                    .stroke(DesignTokens.ink.opacity(0.35), lineWidth: 1)
            }
            .accessibilityLabel("Line for today")
            .toolbar {
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("Done") { focused.wrappedValue = false }
                }
            }
    }
}

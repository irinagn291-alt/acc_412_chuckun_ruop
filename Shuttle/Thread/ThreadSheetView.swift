import SwiftUI

/// Chronological marks, including refusals and midnight drift.
struct ThreadSheetView: View {
    @ObservedObject var store: ShuttleStore
    @Environment(\.dismiss) private var dismiss
    @State private var openID: UUID?

    var body: some View {
        NavigationStack {
            Group {
                if let message = store.bootMessage, store.archive.marks.isEmpty {
                    errorState(message)
                } else if store.archive.marks.isEmpty {
                    empty
                } else {
                    list
                }
            }
            .background(DesignTokens.bg)
            .navigationTitle("Log")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Close") { dismiss() }
                        .frame(minHeight: 44)
                }
            }
        }
    }

    private var list: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: ShuttleChrome.steps(1)) {
                ForEach(logRows) { mark in
                    Button {
                        openID = openID == mark.id ? nil : mark.id
                    } label: {
                        VStack(alignment: .leading, spacing: ShuttleChrome.steps(1)) {
                            Text(label(mark.kind))
                                .font(ShuttleChrome.font(.caption))
                                .foregroundStyle(mark.kind == .pass ? DesignTokens.accent : DesignTokens.muted)
                            Text(ShuttleFormat.dayStamp(mark.dayKey))
                                .font(ShuttleChrome.font(.title))
                                .foregroundStyle(DesignTokens.ink)
                                .lineLimit(1)
                                .minimumScaleFactor(0.6)
                            if !mark.caption.isEmpty {
                                Text(mark.caption)
                                    .font(ShuttleChrome.font(.body))
                                    .foregroundStyle(DesignTokens.ink)
                                    .multilineTextAlignment(.leading)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                            if openID == mark.id {
                                Text(mark.createdAt.formatted(date: .abbreviated, time: .shortened))
                                    .font(ShuttleChrome.font(.body))
                                    .foregroundStyle(DesignTokens.ink)
                                Text(mark.photoFile == nil ? "No photo attached" : "Photo attached")
                                    .font(ShuttleChrome.font(.body))
                                    .foregroundStyle(DesignTokens.ink)
                                Text(mark.voiceFile == nil ? "No voice note" : "Voice note attached")
                                    .font(ShuttleChrome.font(.body))
                                    .foregroundStyle(DesignTokens.ink)
                                if mark.dayKey == store.todayKey && store.phase == .open {
                                    Text("Seat today from the studio to file this line.")
                                        .font(ShuttleChrome.font(.body))
                                        .foregroundStyle(DesignTokens.ink)
                                        .fixedSize(horizontal: false, vertical: true)
                                }
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(ShuttleChrome.steps(2))
                        .background(
                            mark.kind == .pass ? DesignTokens.accent.opacity(0.16) : DesignTokens.surface,
                            in: RoundedRectangle(cornerRadius: ShuttleChrome.cardRadius, style: .continuous)
                        )
                        .overlay {
                            RoundedRectangle(cornerRadius: ShuttleChrome.cardRadius, style: .continuous)
                                .stroke(mark.kind == .pass ? DesignTokens.accent.opacity(0.7) : DesignTokens.ink.opacity(0.2), lineWidth: 1)
                        }
                        .contentShape(RoundedRectangle(cornerRadius: ShuttleChrome.cardRadius, style: .continuous))
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(ShuttleChrome.steps(2))
        }
    }

    private var empty: some View {
        VStack(alignment: .leading, spacing: ShuttleChrome.steps(2)) {
            Image("shu_BareLoomCutout")
                .resizable()
                .scaledToFit()
                .frame(maxHeight: 220)
                .accessibilityHidden(true)
            Text("Nothing is filed yet.")
                .font(ShuttleChrome.font(.title))
                .foregroundStyle(DesignTokens.ink)
                .fixedSize(horizontal: false, vertical: true)
            Text("Open a day on the hub. The mark shows up here.")
                .font(ShuttleChrome.font(.body))
                .foregroundStyle(DesignTokens.ink)
                .fixedSize(horizontal: false, vertical: true)
            Button("Close") { dismiss() }
                .buttonStyle(ShuttleButtonStyle(role: .primary))
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .padding(ShuttleChrome.steps(2))
    }

    private func errorState(_ message: String) -> some View {
        VStack(alignment: .leading, spacing: ShuttleChrome.steps(2)) {
            Text("The log did not load.")
                .font(ShuttleChrome.font(.title))
                .foregroundStyle(DesignTokens.ink)
            Text(message)
                .font(ShuttleChrome.font(.body))
                .foregroundStyle(DesignTokens.ink)
                .fixedSize(horizontal: false, vertical: true)
            Button("Retry") { Task { await store.retryLoad() } }
                .buttonStyle(ShuttleButtonStyle(role: .primary))
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .padding(ShuttleChrome.steps(2))
    }

    /// One card per day. A seated day shows the filing. An open day shows the line still waiting.
    private var logRows: [ThreadMark] {
        var chosen: [Int: ThreadMark] = [:]
        for mark in store.archive.marks where mark.kind == .pass || mark.kind == .shed {
            if mark.kind == .pass || chosen[mark.dayKey] == nil {
                chosen[mark.dayKey] = mark
            }
        }
        return chosen.values.sorted { $0.createdAt > $1.createdAt }
    }

    private func label(_ kind: MarkKind) -> String {
        switch kind {
        case .shed: return "Open"
        case .pass: return "Filed"
        case .slack: return "Closed"
        case .snarl: return "Refused"
        case .drift: return "Midnight"
        }
    }
}

import SwiftUI

/// Prior years that share today's month and day.
struct OnThisDaySheetView: View {
    @ObservedObject var store: ShuttleStore
    @Environment(\.dismiss) private var dismiss
    @State private var openID: UUID?
    @State private var reflected = false

    init(store: ShuttleStore) {
        self.store = store
        #if DEBUG && targetEnvironment(simulator)
        if ReviewLaunch.captureKey == ReviewLaunch.CaptureScreen.archivedOnThisDay.rawValue {
            _openID = State(initialValue: store.onThisDay.first?.id)
        }
        #endif
    }

    var body: some View {
        NavigationStack {
            Group {
                if let message = store.bootMessage, store.onThisDay.isEmpty {
                    status(title: String(localized: "On this day did not load."), body: message, retry: true)
                } else if store.onThisDay.isEmpty {
                    status(
                        title: String(localized: "No earlier year shares this date."),
                        body: String(localized: "When a past year has a filing on this month and day, it glows here."),
                        retry: false
                    )
                } else {
                    ScrollView {
                        VStack(alignment: .leading, spacing: ShuttleChrome.steps(2)) {
                            Image("shu_TwistHero")
                                .resizable()
                                .scaledToFit()
                                .frame(maxHeight: 160)
                                .accessibilityHidden(true)
                            Text(ShuttleFormat.count(store.onThisDay.count))
                                .font(ShuttleChrome.font(.hero))
                                .foregroundStyle(DesignTokens.accent)
                            Text("Earlier filings on this month and day.")
                                .font(ShuttleChrome.font(.body))
                                .foregroundStyle(DesignTokens.ink)
                            ForEach(store.onThisDay) { mark in
                                Button {
                                    openID = openID == mark.id ? nil : mark.id
                                } label: {
                                    VStack(alignment: .leading, spacing: ShuttleChrome.steps(1)) {
                                        Text(ShuttleFormat.dayStamp(mark.dayKey))
                                            .font(ShuttleChrome.font(.title))
                                            .foregroundStyle(DesignTokens.ink)
                                            .lineLimit(1)
                                            .minimumScaleFactor(0.6)
                                        Text(mark.caption.isEmpty ? String(localized: "Filed day.") : mark.caption)
                                            .font(ShuttleChrome.font(.body))
                                            .foregroundStyle(DesignTokens.ink)
                                            .multilineTextAlignment(.leading)
                                            .fixedSize(horizontal: false, vertical: true)
                                        if openID == mark.id {
                                            Text(mark.createdAt.formatted(date: .abbreviated, time: .shortened))
                                                .font(ShuttleChrome.font(.body))
                                                .foregroundStyle(DesignTokens.ink)
                                            Text(mark.photoFile == nil ? "No photo on this filing" : "Photo attached")
                                                .font(ShuttleChrome.font(.body))
                                                .foregroundStyle(DesignTokens.ink)
                                            Text(mark.voiceFile == nil ? "No voice note on this filing" : "Voice note attached")
                                                .font(ShuttleChrome.font(.body))
                                                .foregroundStyle(DesignTokens.ink)
                                        }
                                    }
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .padding(ShuttleChrome.steps(2))
                                    .background(DesignTokens.accent.opacity(0.16), in: RoundedRectangle(cornerRadius: ShuttleChrome.cardRadius, style: .continuous))
                                    .overlay {
                                        RoundedRectangle(cornerRadius: ShuttleChrome.cardRadius, style: .continuous)
                                            .stroke(DesignTokens.accent.opacity(0.55), lineWidth: 1)
                                    }
                                    .contentShape(RoundedRectangle(cornerRadius: ShuttleChrome.cardRadius, style: .continuous))
                                }
                                .buttonStyle(.plain)
                            }
                            Button(reflected ? "Reflection added" : "Add today's reflection") {
                                let prior = store.onThisDay.first?.caption ?? String(localized: "this date")
                                let line = String(localized: "Looking back: \(prior)")
                                store.reviseOpenLine(line)
                                reflected = true
                            }
                            .buttonStyle(ShuttleButtonStyle(role: .primary))
                            .disabled(reflected)
                        }
                        .padding(ShuttleChrome.steps(2))
                    }
                }
            }
            .background(DesignTokens.bg)
            .navigationTitle("On this day")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Close") { dismiss() }
                        .frame(minHeight: 44)
                }
            }
        }
    }

    private func status(title: String, body: String, retry: Bool) -> some View {
        VStack(alignment: .leading, spacing: ShuttleChrome.steps(2)) {
            Image("shu_TwistHero")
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
}

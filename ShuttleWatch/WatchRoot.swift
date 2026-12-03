import SwiftUI

@main
struct ShuttleWatchApp: App {
    var body: some Scene {
        WindowGroup {
            WatchRoot()
        }
    }
}

/// Apple Watch cover. Same today, log, and goals destinations as the phone.
struct WatchRoot: View {
    var body: some View {
        switch ReviewLaunch.screen {
        case "log":
            WatchDestination(
                kicker: "LOG",
                title: "Log",
                line: "Filed days, midnight notes, and refusals stay in time order."
            )
        case "goals":
            WatchDestination(
                kicker: "GOALS",
                title: "Year",
                line: "Each filed day adds a row to the year."
            )
        default:
            WatchDestination(
                kicker: "TODAY",
                title: "Seat",
                line: "Today is open. Seat it to file this day."
            )
        }
    }
}

private struct WatchDestination: View {
    var kicker: LocalizedStringKey
    var title: LocalizedStringKey
    var line: LocalizedStringKey

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(kicker)
                .font(.caption2)
                .foregroundStyle(.secondary)
            Text(title)
                .font(.title3)
                .foregroundStyle(.primary)
            Text(line)
                .font(.footnote)
                .foregroundStyle(.primary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .padding(8)
    }
}

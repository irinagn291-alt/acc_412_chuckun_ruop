import SwiftUI

/// Three pages. Skip still writes defaults and finishes.
struct OnboardingView: View {
    var finish: () -> Void
    @State private var page = 0

    var body: some View {
        VStack(alignment: .leading, spacing: ShuttleChrome.steps(2)) {
            TabView(selection: $page) {
                pageView(
                    image: "shu_Onboarding1",
                    title: String(localized: "A private diary of days."),
                    body: String(localized: "The archived diary stays on this device. You write a line to open today, then seat the day on one timeline."),
                    tag: 0
                )
                pageView(
                    image: "shu_Onboarding2",
                    title: String(localized: "Open, then seat."),
                    body: String(localized: "Opening starts today. Seating files an optional photo or voice note. The year counts every filed day."),
                    tag: 1
                )
                pageView(
                    image: "shu_Onboarding3",
                    title: String(localized: "The year becomes a record."),
                    body: String(localized: "Open the year to read density. Earlier years that share this date show up together."),
                    tag: 2
                )
            }
            .tabViewStyle(.page(indexDisplayMode: .always))
            .frame(maxHeight: .infinity)

            Button(page < 2 ? "Next" : "Continue") {
                if page < 2 {
                    page += 1
                } else {
                    finish()
                }
            }
            .buttonStyle(ShuttleButtonStyle(role: .primary))

            Button("Skip") { finish() }
                .buttonStyle(ShuttleButtonStyle(role: .ghost))
        }
        .padding(ShuttleChrome.steps(2))
        .background(DesignTokens.bg.ignoresSafeArea())
    }

    private func pageView(image: String, title: String, body: String, tag: Int) -> some View {
        VStack(alignment: .leading, spacing: ShuttleChrome.steps(2)) {
            Image(image)
                .resizable()
                .scaledToFit()
                .frame(maxWidth: .infinity, maxHeight: 360)
                .accessibilityHidden(true)
            Text(title)
                .font(ShuttleChrome.font(.title))
                .foregroundStyle(DesignTokens.ink)
                .fixedSize(horizontal: false, vertical: true)
            Text(body)
                .font(ShuttleChrome.font(.body))
                .foregroundStyle(DesignTokens.ink)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
        .tag(tag)
    }
}

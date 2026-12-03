import SwiftUI

/// Root. Onboarding until the flag is set, then the hub. Review covers open after boot.
struct ContentView: View {
    @StateObject private var store = ShuttleStore()

    init() {}

    #if DEBUG && targetEnvironment(simulator)
    init(reviewStore: ShuttleStore) {
        _store = StateObject(wrappedValue: reviewStore)
    }
    #endif

    var body: some View {
        Group {
            if !store.ready {
                ProgressView()
                    .tint(DesignTokens.accent)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(DesignTokens.bg.ignoresSafeArea())
            } else if store.archive.onboardingComplete {
                HubView(store: store)
            } else {
                OnboardingView {
                    store.finishOnboarding()
                }
            }
        }
        .preferredColorScheme(.dark)
        .task {
            ReviewLaunch.disableAnimationsIfNeeded()
            if !store.ready {
                await store.boot()
            }
        }
    }
}

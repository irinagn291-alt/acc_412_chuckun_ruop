import SwiftUI

/// Same prior-year list, named so the review driver can open it on its own key.
struct OnThisDaySheetViewScreen: View {
    @ObservedObject var store: ShuttleStore

    var body: some View {
        OnThisDaySheetView(store: store)
    }
}

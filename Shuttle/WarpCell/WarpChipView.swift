import SwiftUI

/// Header chip for today's warp density. Opens the year cloth.
struct WarpChipView: View {
    var count: Int
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            ShuttleChip(title: String(localized: "Year \(ShuttleFormat.count(count))"), systemImage: "square.grid.3x3")
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Open the year, \(ShuttleFormat.count(count)) days filed this year")
    }
}

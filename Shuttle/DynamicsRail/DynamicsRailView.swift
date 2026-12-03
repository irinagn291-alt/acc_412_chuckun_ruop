import SpriteKit
import SwiftUI
import UIKit

/// Vertical warp of day beads. The open day sits first. Every bead is a button.
struct DynamicsRailView: View {
    var beads: [RailBead]
    var pulseToken: Int
    var reduceMotion: Bool
    var onSelect: (RailBead) -> Void

    private var ordered: [RailBead] {
        beads.enumerated().sorted { lhs, rhs in
            if lhs.element.open != rhs.element.open { return lhs.element.open }
            return lhs.offset < rhs.offset
        }.map(\.element)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: ShuttleChrome.steps(1)) {
            ForEach(ordered) { bead in
                Button {
                    onSelect(bead)
                } label: {
                    BeadCard(bead: bead, prominent: bead.open)
                }
                .buttonStyle(.plain)
                .accessibilityHint(bead.open ? "Opens the day you can seat" : "Opens this filed day")
            }
        }
        .opacity(reduceMotion ? 1 : 1)
        .animation(reduceMotion ? nil : .easeOut(duration: ShuttleChrome.fade), value: pulseToken)
    }
}

struct BeadCard: View {
    var bead: RailBead
    var prominent: Bool

    var body: some View {
        HStack(alignment: .top, spacing: ShuttleChrome.steps(1)) {
            RoundedRectangle(cornerRadius: 1, style: .continuous)
                .fill(bead.open ? DesignTokens.accent : DesignTokens.accent.opacity(0.7))
                .frame(width: 3)
            VStack(alignment: .leading, spacing: ShuttleChrome.steps(1)) {
                Text(bead.open ? "Open day" : "Filed")
                    .font(ShuttleChrome.font(.caption))
                    .foregroundStyle(bead.open ? DesignTokens.accent : DesignTokens.muted)
                Text(bead.stamp)
                    .font(prominent ? ShuttleChrome.font(.title) : ShuttleChrome.font(.label))
                    .foregroundStyle(DesignTokens.ink)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                Text(bead.caption)
                    .font(ShuttleChrome.font(.body))
                    .foregroundStyle(DesignTokens.ink)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(ShuttleChrome.steps(2))
        .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
        .background(
            bead.open ? DesignTokens.accent.opacity(0.16) : DesignTokens.ink.opacity(0.08),
            in: RoundedRectangle(cornerRadius: ShuttleChrome.cardRadius, style: .continuous)
        )
        .overlay {
            RoundedRectangle(cornerRadius: ShuttleChrome.cardRadius, style: .continuous)
                .stroke(bead.open ? DesignTokens.accent.opacity(0.9) : DesignTokens.ink.opacity(0.35), lineWidth: 1)
        }
        .contentShape(RoundedRectangle(cornerRadius: ShuttleChrome.cardRadius, style: .continuous))
    }
}

struct RailBead: Identifiable, Equatable {
    var id: UUID
    var dayKey: Int
    var caption: String
    var stamp: String
    var open: Bool
}

final class DynamicsRailHost: UIView {
    let layout = DynamicsRailLayout()
    lazy var collection: UICollectionView = {
        let view = UICollectionView(frame: .zero, collectionViewLayout: layout)
        view.backgroundColor = .clear
        view.register(BeadCell.self, forCellWithReuseIdentifier: BeadCell.reuse)
        view.translatesAutoresizingMaskIntoConstraints = false
        return view
    }()

    let pulseView = SKView()
    let scene = ShuttlePulseScene(size: CGSize(width: 200, height: 200))
    lazy var animator = UIDynamicAnimator(referenceView: collection)

    override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = DesignTokens.surfaceUI
        layer.cornerRadius = ShuttleChrome.cardRadius
        layer.masksToBounds = true
        addSubview(collection)
        pulseView.allowsTransparency = true
        pulseView.backgroundColor = .clear
        pulseView.presentScene(scene)
        pulseView.isUserInteractionEnabled = false
        pulseView.translatesAutoresizingMaskIntoConstraints = false
        addSubview(pulseView)
        NSLayoutConstraint.activate([
            collection.leadingAnchor.constraint(equalTo: leadingAnchor),
            collection.trailingAnchor.constraint(equalTo: trailingAnchor),
            collection.topAnchor.constraint(equalTo: topAnchor),
            collection.bottomAnchor.constraint(equalTo: bottomAnchor),
            pulseView.leadingAnchor.constraint(equalTo: leadingAnchor),
            pulseView.trailingAnchor.constraint(equalTo: trailingAnchor),
            pulseView.topAnchor.constraint(equalTo: topAnchor),
            pulseView.bottomAnchor.constraint(equalTo: bottomAnchor)
        ])
    }

    required init?(coder: NSCoder) {
        return nil
    }
}

final class BeadCell: UICollectionViewCell {
    static let reuse = "BeadCell"
    private let caption = UILabel()
    private let stamp = UILabel()
    private let rule = UIView()

    override init(frame: CGRect) {
        super.init(frame: frame)
        contentView.layer.cornerRadius = ShuttleChrome.chipRadius
        contentView.layer.borderWidth = 1
        contentView.layer.borderColor = DesignTokens.inkUI.withAlphaComponent(0.35).cgColor
        contentView.backgroundColor = DesignTokens.inkUI.withAlphaComponent(0.08)
        caption.font = UIFont(name: DesignTokens.fontFamily, size: 18) ?? UIFont.systemFont(ofSize: 18)
        caption.textColor = DesignTokens.inkUI
        caption.numberOfLines = 2
        stamp.font = UIFont(name: DesignTokens.fontFamily, size: 12) ?? UIFont.systemFont(ofSize: 12)
        stamp.textColor = DesignTokens.mutedUI
        rule.backgroundColor = DesignTokens.accentUI
        for item in [caption, stamp, rule] {
            item.translatesAutoresizingMaskIntoConstraints = false
            contentView.addSubview(item)
        }
        NSLayoutConstraint.activate([
            rule.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 12),
            rule.widthAnchor.constraint(equalToConstant: 2),
            rule.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 12),
            rule.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -12),
            stamp.leadingAnchor.constraint(equalTo: rule.trailingAnchor, constant: 10),
            stamp.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 10),
            stamp.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -12),
            caption.leadingAnchor.constraint(equalTo: stamp.leadingAnchor),
            caption.trailingAnchor.constraint(equalTo: stamp.trailingAnchor),
            caption.topAnchor.constraint(equalTo: stamp.bottomAnchor, constant: 4),
            caption.bottomAnchor.constraint(lessThanOrEqualTo: contentView.bottomAnchor, constant: -10)
        ])
    }

    required init?(coder: NSCoder) {
        return nil
    }

    func apply(_ bead: RailBead) {
        caption.text = bead.caption
        stamp.text = bead.stamp
        contentView.layer.borderColor = bead.open
            ? DesignTokens.accentUI.withAlphaComponent(0.9).cgColor
            : DesignTokens.inkUI.withAlphaComponent(0.35).cgColor
        accessibilityLabel = bead.open ? "Open shed. \(bead.caption)" : "Seated pass. \(bead.caption)"
    }
}

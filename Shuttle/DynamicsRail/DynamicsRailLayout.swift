import UIKit

/// Vertical warp. Seated beads stack on the rail. The open shuttle sits one slot below them.
final class DynamicsRailLayout: UICollectionViewFlowLayout {
    override init() {
        super.init()
        scrollDirection = .vertical
        minimumLineSpacing = ShuttleChrome.steps(2)
        minimumInteritemSpacing = ShuttleChrome.steps(2)
        let inset = ShuttleChrome.steps(2)
        sectionInset = UIEdgeInsets(top: inset, left: inset, bottom: inset, right: inset)
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
    }

    override func prepare() {
        super.prepare()
        guard let collectionView else { return }
        let width = collectionView.bounds.width - sectionInset.left - sectionInset.right
        itemSize = CGSize(width: max(width, 44), height: 88)
    }

    override func shouldInvalidateLayout(forBoundsChange newBounds: CGRect) -> Bool {
        collectionView.map { abs($0.bounds.width - newBounds.width) > 0.5 } ?? true
    }
}

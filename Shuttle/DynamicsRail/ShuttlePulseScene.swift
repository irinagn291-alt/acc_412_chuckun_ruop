import SpriteKit

/// One transparent particle pulse when a pass seats. Hub is the only custom-rendered surface.
final class ShuttlePulseScene: SKScene {
    override init(size: CGSize) {
        super.init(size: size)
        backgroundColor = .clear
        scaleMode = .resizeFill
    }

    required init?(coder aDecoder: NSCoder) {
        super.init(coder: aDecoder)
        backgroundColor = .clear
    }

    func pulse(at point: CGPoint) {
        removeAllChildren()
        let node = SKEmitterNode()
        node.particleTexture = SKTexture(image: Self.dot())
        node.particleBirthRate = 80
        node.numParticlesToEmit = 28
        node.particleLifetime = 0.35
        node.particleLifetimeRange = 0.1
        node.particleSpeed = 40
        node.particleSpeedRange = 20
        node.emissionAngleRange = .pi * 2
        node.particleScale = 0.15
        node.particleScaleRange = 0.08
        node.particleAlpha = 0.8
        node.particleAlphaSpeed = -2
        node.particleColor = DesignTokens.accentUI
        node.particleColorBlendFactor = 1
        node.position = point
        addChild(node)
    }

    private static func dot() -> UIImage {
        let renderer = UIGraphicsImageRenderer(size: CGSize(width: 8, height: 8))
        return renderer.image { context in
            UIColor.white.setFill()
            context.cgContext.fillEllipse(in: CGRect(x: 0, y: 0, width: 8, height: 8))
        }
    }
}

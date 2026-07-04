import SpriteKit
import SwiftUI

/// SpriteKit 파티클 오버레이.
/// 텍스처는 런타임에 코드로 생성한다(외부 이미지 자산 없음).
/// - 먼지: 광원 속을 떠다니는 부유 입자 (전 씬 공통, 씬 팔레트 색)
/// - 잔불: 거실의 미세한 불티 기억
/// - 안개: 전환·심판의 방의 낮게 깔리는 연무
enum ParticleFactory {
    /// 부드러운 원형 입자 텍스처 (반경 방향 페이드)
    static func softCircleTexture(diameter: CGFloat = 24) -> SKTexture {
        let renderer = UIGraphicsImageRenderer(size: CGSize(width: diameter, height: diameter))
        let image = renderer.image { ctx in
            let colors = [UIColor.white.cgColor, UIColor.white.withAlphaComponent(0).cgColor] as CFArray
            guard let gradient = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: colors, locations: [0, 1]) else { return }
            let center = CGPoint(x: diameter / 2, y: diameter / 2)
            ctx.cgContext.drawRadialGradient(
                gradient, startCenter: center, startRadius: 0,
                endCenter: center, endRadius: diameter / 2, options: []
            )
        }
        return SKTexture(image: image)
    }

    static func dustEmitter(color: UIColor, area: CGSize) -> SKEmitterNode {
        let emitter = SKEmitterNode()
        emitter.particleTexture = softCircleTexture()
        emitter.particleBirthRate = 5
        emitter.particleLifetime = 14
        emitter.particleLifetimeRange = 6
        emitter.particlePositionRange = CGVector(dx: area.width, dy: area.height)
        emitter.particleSpeed = 5
        emitter.particleSpeedRange = 4
        emitter.emissionAngle = .pi / 2
        emitter.emissionAngleRange = .pi
        emitter.particleAlpha = 0
        emitter.particleAlphaSequence = SKKeyframeSequence(
            keyframeValues: [0.0, 0.28, 0.28, 0.0],
            times: [0.0, 0.2, 0.8, 1.0]
        )
        emitter.particleScale = 0.10
        emitter.particleScaleRange = 0.08
        emitter.particleColor = color
        emitter.particleColorBlendFactor = 1
        emitter.particleBlendMode = .add
        return emitter
    }

    static func emberEmitter(color: UIColor, width: CGFloat) -> SKEmitterNode {
        let emitter = SKEmitterNode()
        emitter.particleTexture = softCircleTexture(diameter: 12)
        emitter.particleBirthRate = 1.6
        emitter.particleLifetime = 7
        emitter.particleLifetimeRange = 3
        emitter.particlePositionRange = CGVector(dx: width, dy: 20)
        emitter.particleSpeed = 16
        emitter.particleSpeedRange = 8
        emitter.emissionAngle = .pi / 2
        emitter.emissionAngleRange = .pi / 7
        emitter.yAcceleration = 4
        emitter.particleAlphaSequence = SKKeyframeSequence(
            keyframeValues: [0.0, 0.5, 0.0],
            times: [0.0, 0.25, 1.0]
        )
        emitter.particleScale = 0.07
        emitter.particleScaleRange = 0.05
        emitter.particleScaleSpeed = -0.008
        emitter.particleColor = color
        emitter.particleColorBlendFactor = 1
        emitter.particleBlendMode = .add
        return emitter
    }

    static func fogEmitter(color: UIColor, area: CGSize) -> SKEmitterNode {
        let emitter = SKEmitterNode()
        emitter.particleTexture = softCircleTexture(diameter: 128)
        emitter.particleBirthRate = 2.2
        emitter.particleLifetime = 10
        emitter.particleLifetimeRange = 4
        emitter.particlePositionRange = CGVector(dx: area.width * 1.2, dy: area.height * 0.3)
        emitter.particleSpeed = 12
        emitter.particleSpeedRange = 8
        emitter.emissionAngle = 0
        emitter.emissionAngleRange = .pi / 5
        emitter.particleAlphaSequence = SKKeyframeSequence(
            keyframeValues: [0.0, 0.16, 0.16, 0.0],
            times: [0.0, 0.25, 0.75, 1.0]
        )
        emitter.particleScale = 2.4
        emitter.particleScaleRange = 1.2
        emitter.particleColor = color
        emitter.particleColorBlendFactor = 1
        emitter.particleBlendMode = .alpha
        return emitter
    }
}

/// 씬별 파티클을 담는 투명 SKScene
final class AtmosphereScene: SKScene {
    private var configuredKey: SceneArtKey?
    private var accent: UIColor = .white
    private var fog: UIColor = .gray
    private var reduceMotion = false

    func configure(key: SceneArtKey, accent: UIColor, fog: UIColor, reduceMotion: Bool) {
        guard configuredKey != key || self.reduceMotion != reduceMotion else { return }
        configuredKey = key
        self.accent = accent
        self.fog = fog
        self.reduceMotion = reduceMotion
        rebuild()
    }

    override func didMove(to view: SKView) {
        backgroundColor = .clear
        scaleMode = .resizeFill
        view.allowsTransparency = true
        rebuild()
    }

    override func didChangeSize(_ oldSize: CGSize) {
        rebuild()
    }

    private func rebuild() {
        removeAllChildren()
        guard let key = configuredKey, size.width > 0, !reduceMotion else { return }

        // 전 씬 공통 — 빛 속의 먼지 (마지막 방 제외)
        if key != .lastRoom {
            let dust = ParticleFactory.dustEmitter(color: accent, area: size)
            dust.position = CGPoint(x: size.width / 2, y: size.height / 2)
            dust.advanceSimulationTime(12)
            addChild(dust)
        }

        switch key {
        case .livingRoom:
            // 그날 밤의 불티에 대한 기억 — 아주 드물게 떠오르는 잔불
            let embers = ParticleFactory.emberEmitter(color: accent, width: size.width * 0.8)
            embers.position = CGPoint(x: size.width / 2, y: size.height * 0.1)
            addChild(embers)
        case .judgement:
            // 낮게 깔린 연무
            let fogNode = ParticleFactory.fogEmitter(color: fog, area: size)
            fogNode.position = CGPoint(x: size.width / 2, y: size.height * 0.15)
            fogNode.advanceSimulationTime(8)
            addChild(fogNode)
        default:
            break
        }
    }
}

/// SwiftUI 래퍼
struct AtmosphereView: View {
    let artKey: SceneArtKey
    let palette: ScenePalette
    let reduceMotion: Bool

    @State private var scene = AtmosphereScene()

    var body: some View {
        SpriteView(scene: scene, options: [.allowsTransparency])
            .onAppear { sync() }
            .onChange(of: artKey) { sync() }
            .onChange(of: reduceMotion) { sync() }
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }

    private func sync() {
        scene.configure(
            key: artKey,
            accent: UIColor(palette.accentColor),
            fog: UIColor(palette.fogColor),
            reduceMotion: reduceMotion
        )
    }
}

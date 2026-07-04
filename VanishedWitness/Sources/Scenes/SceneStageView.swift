import SwiftUI

/// 씬 스테이지 — 하나의 공간을 렌더링하는 공통 뷰.
/// 절차적 배경 아트 + 시차 + 파티클 + 조명 + 핫스팟/출구 상호작용으로 구성된다.
struct SceneStageView: View {
    @Environment(GameEngine.self) private var engine
    let scene: SceneDefinition
    let parallaxTilt: CGSize

    private var reduceMotion: Bool {
        engine.settings.effectiveReduceMotion
    }

    var body: some View {
        GeometryReader { geometry in
            ZStack {
                // 배경 아트 (시차 레이어 — 화면보다 약간 크게 그려 여백 없이 움직인다)
                SceneArtView(key: scene.artKey, palette: scene.palette)
                    .frame(
                        width: geometry.size.width * 1.06,
                        height: geometry.size.height * 1.06
                    )
                    .offset(parallaxOffset(strength: 10))
                    .position(x: geometry.size.width / 2, y: geometry.size.height / 2)

                // 대기 파티클
                AtmosphereView(
                    artKey: scene.artKey,
                    palette: scene.palette,
                    reduceMotion: reduceMotion
                )

                // 조명
                LightingOverlayView(preset: engine.lightingPreset, reduceMotion: reduceMotion)

                // 핫스팟
                ForEach(scene.hotspots) { hotspot in
                    hotspotButton(hotspot, in: geometry.size)
                }

                // 출구
                exitButton(in: geometry.size)
            }
        }
        .ignoresSafeArea()
    }

    private func parallaxOffset(strength: CGFloat) -> CGSize {
        guard !reduceMotion else { return .zero }
        let intensity = CGFloat(scene.parallaxIntensity)
        return CGSize(
            width: parallaxTilt.width * strength * intensity,
            height: parallaxTilt.height * strength * intensity * 0.6
        )
    }

    // MARK: - 핫스팟

    private func hotspotButton(_ hotspot: HotspotDefinition, in size: CGSize) -> some View {
        let solved = hotspot.puzzleId.map { engine.isPuzzleSolved($0) } ?? false
        let locked = !engine.isHotspotUnlocked(hotspot)

        return Button {
            engine.tapHotspot(hotspot)
        } label: {
            ZStack {
                // 터치 영역 (보이지 않음)
                Rectangle()
                    .fill(Color.clear)
                    .frame(width: max(64, hotspot.w * size.width), height: max(64, hotspot.h * size.height))

                // 인터랙션 마커 — 은은하게 숨쉬는 링
                HotspotMarker(
                    symbol: hotspot.symbol,
                    accent: scene.palette.accentColor,
                    subdued: solved || locked,
                    reduceMotion: reduceMotion
                )
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(PressableButtonStyle())
        .position(x: hotspot.x * size.width, y: hotspot.y * size.height)
        .accessibilityLabel(hotspot.name)
        .accessibilityHint(locked ? "아직 잠겨 있습니다." : hotspot.a11yHint)
    }

    private func exitButton(in size: CGSize) -> some View {
        let unlocked = engine.isExitUnlocked
        return Button {
            engine.tapExit()
        } label: {
            VStack(spacing: 6) {
                Image(systemName: unlocked ? "door.left.hand.open" : "door.left.hand.closed")
                    .font(.system(size: 26, weight: .light))
                    .foregroundStyle(unlocked ? scene.palette.accentColor : Theme.inkDim.opacity(0.5))
                if unlocked {
                    Text(scene.exit.name)
                        .font(Theme.caption)
                        .foregroundStyle(scene.palette.accentColor.opacity(0.9))
                }
            }
            .padding(14)
            .background(
                Circle()
                    .fill(scene.palette.accentColor.opacity(unlocked ? 0.10 : 0.0))
                    .blur(radius: 8)
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(PressableButtonStyle())
        .position(x: scene.exit.x * size.width, y: scene.exit.y * size.height)
        .opacity(unlocked ? 1 : 0.65)
        .animation(.easeInOut(duration: 0.8), value: unlocked)
        .accessibilityLabel(unlocked ? "출구: \(scene.exit.name)" : "잠긴 출구")
        .accessibilityHint(unlocked ? "다음 공간으로 이동합니다." : scene.exit.lockedPrompt)
    }
}

/// 핫스팟 마커 — 부드럽게 숨쉬는 발광 링과 심벌
private struct HotspotMarker: View {
    let symbol: String
    let accent: Color
    let subdued: Bool
    let reduceMotion: Bool

    @State private var breathing = false

    var body: some View {
        ZStack {
            Circle()
                .strokeBorder(accent.opacity(subdued ? 0.18 : 0.5), lineWidth: 1.5)
                .frame(width: 40, height: 40)
                .scaleEffect(breathing && !reduceMotion ? 1.12 : 1.0)
                .opacity(breathing && !reduceMotion ? 0.6 : 1.0)
            Circle()
                .fill(accent.opacity(subdued ? 0.06 : 0.14))
                .frame(width: 34, height: 34)
            Image(systemName: symbol)
                .font(.system(size: 14, weight: .light))
                .foregroundStyle(accent.opacity(subdued ? 0.4 : 0.95))
        }
        .onAppear {
            guard !reduceMotion else { return }
            withAnimation(.easeInOut(duration: 2.2).repeatForever(autoreverses: true)) {
                breathing = true
            }
        }
    }
}

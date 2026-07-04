import SwiftUI

/// 조명 오버레이 — 씬 아트 위에 겹쳐 기획서의 조명 흐름을 구현한다.
/// 프리셋 전환은 GameEngine이 withAnimation으로 크로스페이드하고,
/// 형광등 깜빡임 같은 시간 기반 효과는 TimelineView로 렌더링한다.
struct LightingOverlayView: View {
    let preset: LightingPreset
    let reduceMotion: Bool

    var body: some View {
        ZStack {
            baseWash
            vignette
            if preset == .coldFluorescent && !reduceMotion {
                flicker
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    /// 프리셋별 화면 전체 워시
    @ViewBuilder
    private var baseWash: some View {
        switch preset {
        case .memorialWarm:
            Color(hex: "#C9A468").opacity(0.06)
        case .memorialDim:
            Color.black.opacity(0.45)
        case .sunsetNostalgia:
            LinearGradient(
                colors: [Color(hex: "#D98E4A").opacity(0.10), Color.black.opacity(0.25)],
                startPoint: .top, endPoint: .bottom
            )
        case .coldFluorescent:
            Color(hex: "#9FD3DB").opacity(0.05)
        case .warmLamp:
            RadialGradient(
                colors: [Color(hex: "#E0B36B").opacity(0.10), Color.black.opacity(0.40)],
                center: UnitPoint(x: 0.48, y: 0.42),
                startRadius: 40, endRadius: 500
            )
        case .redSpotlight:
            ZStack {
                Color.black.opacity(0.30)
                RadialGradient(
                    colors: [Color(hex: "#B33A3A").opacity(0.12), Color.clear],
                    center: UnitPoint(x: 0.5, y: 0.45),
                    startRadius: 30, endRadius: 420
                )
            }
        case .shadowlessWhite:
            Color.white.opacity(0.04)
        case .blackout:
            Color.black
        }
    }

    /// 시네마틱 비네트 (마지막 방·암전 제외)
    @ViewBuilder
    private var vignette: some View {
        if preset != .shadowlessWhite && preset != .blackout {
            RadialGradient(
                colors: [Color.clear, Color.black.opacity(preset == .redSpotlight ? 0.55 : 0.35)],
                center: .center, startRadius: 180, endRadius: 620
            )
        }
    }

    /// 형광등 깜빡임 — 불규칙한 밝기 흔들림
    private var flicker: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30.0)) { timeline in
            let t = timeline.date.timeIntervalSinceReferenceDate
            // 유사 난수 깜빡임: 대부분 안정, 간헐적으로 어두워짐
            let seed = sin(t * 13.7) * sin(t * 3.1) * sin(t * 41.3)
            let dip = seed > 0.82 ? 0.18 : (seed < -0.9 ? 0.10 : 0.0)
            Color.black.opacity(dip)
        }
    }
}

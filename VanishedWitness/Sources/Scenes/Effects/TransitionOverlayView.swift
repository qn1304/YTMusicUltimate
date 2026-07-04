import SwiftUI

/// 공간 전환 오버레이.
/// 기획서의 전환 방식(안개·통로·어둠·순백·페이드)을 스타일별로 구현한다.
/// GameEngine.transitionActive가 켜지면 화면을 덮고, 씬 교체 후 걷힌다.
struct TransitionOverlayView: View {
    let style: TransitionStyle
    let active: Bool
    let fogColor: Color

    var body: some View {
        ZStack {
            switch style {
            case .fog:
                // Scene 1→2 — 옅은 안개가 차오르며 시야 전환
                ZStack {
                    fogColor.opacity(active ? 0.96 : 0)
                    if active {
                        FogDriftView(color: fogColor)
                            .transition(.opacity)
                    }
                }
            case .door:
                Color.black.opacity(active ? 1 : 0)
            case .darkness:
                // Scene 4→5 — 가장자리부터 어둠이 조여든다
                RadialGradient(
                    colors: [Color.black.opacity(active ? 1 : 0), Color.black.opacity(active ? 1 : 0)],
                    center: .center,
                    startRadius: active ? 0 : 500,
                    endRadius: active ? 100 : 900
                )
                .background(Color.black.opacity(active ? 1 : 0))
            case .whiteout:
                // Scene 5→6 — 정적 속에서 순백으로
                Color(hex: "#F5F4F1").opacity(active ? 1 : 0)
            case .fade:
                Color.black.opacity(active ? 1 : 0)
            }
        }
        .ignoresSafeArea()
        .allowsHitTesting(active)
        .accessibilityHidden(true)
    }
}

/// 전환 중 흐르는 안개 결
private struct FogDriftView: View {
    let color: Color

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30.0)) { timeline in
            let t = timeline.date.timeIntervalSinceReferenceDate
            Canvas { context, size in
                for i in 0..<5 {
                    let phase = t * (0.05 + Double(i) * 0.018) + Double(i) * 1.7
                    let x = (sin(phase) * 0.5 + 0.5) * size.width
                    let y = size.height * (0.15 + Double(i) * 0.18)
                    let r = size.width * 0.45
                    context.fill(
                        Path(ellipseIn: CGRect(x: x - r, y: y - r * 0.4, width: r * 2, height: r * 0.8)),
                        with: .radialGradient(
                            Gradient(colors: [Color.white.opacity(0.08), .clear]),
                            center: CGPoint(x: x, y: y),
                            startRadius: 0, endRadius: r
                        )
                    )
                }
            }
        }
    }
}

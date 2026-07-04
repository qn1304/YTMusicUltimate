import SwiftUI

/// 절차적 씬 배경 아트.
///
/// 모든 장면은 외부 이미지 없이 Canvas로 렌더링되는 원본 저작물이다.
/// 사실적 묘사 대신 '기억 속 공간'의 실루엣과 빛을 그리는 저채도 시네마틱 스타일 —
/// 한 가지 아트 디렉션(어둠 속 실루엣 + 단일 광원)을 전 씬에서 유지한다.
struct SceneArtView: View {
    let key: SceneArtKey
    let palette: ScenePalette

    var body: some View {
        Canvas(rendersAsynchronously: true) { context, size in
            let art = SceneArtRenderer(context: context, size: size, palette: palette)
            switch key {
            case .memorial: art.drawMemorial()
            case .livingRoom: art.drawLivingRoom()
            case .archive: art.drawArchive()
            case .bedroom: art.drawBedroom()
            case .judgement: art.drawJudgement()
            case .lastRoom: art.drawLastRoom()
            }
        }
        .drawingGroup()
        .accessibilityHidden(true)
    }
}

/// Canvas 위에 씬을 그리는 렌더러. 좌표는 전부 정규화(0...1) 기준.
private struct SceneArtRenderer {
    let context: GraphicsContext
    let size: CGSize
    let palette: ScenePalette

    private var bg: Color { palette.backgroundColor }
    private var mid: Color { palette.midgroundColor }
    private var accent: Color { palette.accentColor }

    private func rect(_ x: Double, _ y: Double, _ w: Double, _ h: Double) -> CGRect {
        CGRect(x: x * size.width, y: y * size.height, width: w * size.width, height: h * size.height)
    }

    private func fillBase() {
        context.fill(
            Path(CGRect(origin: .zero, size: size)),
            with: .linearGradient(
                Gradient(colors: [mid, bg]),
                startPoint: .zero,
                endPoint: CGPoint(x: 0, y: size.height)
            )
        )
        // 바닥
        context.fill(
            Path(rect(0, 0.82, 1, 0.18)),
            with: .linearGradient(
                Gradient(colors: [bg.opacity(0.0), bg.opacity(0.9)]),
                startPoint: CGPoint(x: 0, y: size.height * 0.82),
                endPoint: CGPoint(x: 0, y: size.height)
            )
        )
    }

    /// 부드러운 광원
    private func glow(at center: CGPoint, radius: Double, color: Color, opacity: Double) {
        let r = radius * min(size.width, size.height)
        context.fill(
            Path(ellipseIn: CGRect(x: center.x - r, y: center.y - r, width: r * 2, height: r * 2)),
            with: .radialGradient(
                Gradient(colors: [color.opacity(opacity), color.opacity(0)]),
                center: center, startRadius: 0, endRadius: r
            )
        )
    }

    private func point(_ x: Double, _ y: Double) -> CGPoint {
        CGPoint(x: x * size.width, y: y * size.height)
    }

    private func fill(_ path: Path, _ color: Color) {
        context.fill(path, with: .color(color))
    }

    private func rounded(_ r: CGRect, _ radius: CGFloat) -> Path {
        Path(roundedRect: r, cornerRadius: radius)
    }

    // MARK: - Scene 1. 추모관

    func drawMemorial() {
        fillBase()
        // 천장의 따뜻한 조문 조명 세 개
        for x in [0.25, 0.5, 0.75] {
            glow(at: point(x, 0.08), radius: 0.30, color: accent, opacity: 0.20)
        }
        // 영정 액자 (중앙) — 은은한 후광
        glow(at: point(0.5, 0.34), radius: 0.34, color: accent, opacity: 0.16)
        fill(rounded(rect(0.39, 0.18, 0.22, 0.30), 4), mid.opacity(0.9))
        context.stroke(rounded(rect(0.39, 0.18, 0.22, 0.30), 4), with: .color(accent.opacity(0.55)), lineWidth: 2)
        // 액자 속 실루엣
        fill(Path(ellipseIn: rect(0.465, 0.235, 0.07, 0.09)), bg.opacity(0.85))
        fill(rounded(rect(0.445, 0.335, 0.11, 0.12), 8), bg.opacity(0.85))
        // 검은 리본
        fill(rounded(rect(0.375, 0.165, 0.25, 0.018), 2), Color.black.opacity(0.7))
        // 제단
        fill(rounded(rect(0.30, 0.50, 0.40, 0.035), 3), mid)
        fill(rounded(rect(0.33, 0.535, 0.34, 0.24), 2), bg.opacity(0.85))
        // 국화 — 흰 원 클러스터
        for (x, y, r) in [(0.16, 0.66, 0.028), (0.20, 0.63, 0.024), (0.13, 0.62, 0.022),
                          (0.18, 0.70, 0.026), (0.83, 0.66, 0.028), (0.87, 0.63, 0.024),
                          (0.80, 0.62, 0.022), (0.85, 0.70, 0.026)] {
            let rr = r * Double(min(size.width, size.height))
            let c = point(x, y)
            fill(Path(ellipseIn: CGRect(x: c.x - rr, y: c.y - rr, width: rr * 2, height: rr * 2)),
                 Theme.paper.opacity(0.75))
        }
        // 방명록 받침대
        fill(rounded(rect(0.60, 0.76, 0.20, 0.03), 2), mid)
        fill(rounded(rect(0.63, 0.79, 0.14, 0.13), 2), mid.opacity(0.7))
        fill(rounded(rect(0.615, 0.735, 0.17, 0.035), 2), Theme.paper.opacity(0.5))
    }

    // MARK: - Scene 2. 그날의 거실

    func drawLivingRoom() {
        fillBase()
        // 창 너머 노을
        fill(rounded(rect(0.60, 0.12, 0.30, 0.34), 3), bg.opacity(0.9))
        context.fill(
            Path(roundedRect: rect(0.615, 0.135, 0.27, 0.31), cornerRadius: 2),
            with: .linearGradient(
                Gradient(colors: [accent.opacity(0.75), Color(hex: "#7A3A28").opacity(0.8), bg]),
                startPoint: point(0.6, 0.13), endPoint: point(0.6, 0.45)
            )
        )
        glow(at: point(0.75, 0.28), radius: 0.4, color: accent, opacity: 0.22)
        // 창살
        fill(rect(0.745, 0.135, 0.008, 0.31).path, bg.opacity(0.9))
        fill(rect(0.615, 0.28, 0.27, 0.007).path, bg.opacity(0.9))
        // 벽 그을음 — 위쪽 가장자리
        context.fill(
            Path(CGRect(x: 0, y: 0, width: size.width, height: size.height * 0.10)),
            with: .linearGradient(
                Gradient(colors: [Color.black.opacity(0.75), Color.black.opacity(0)]),
                startPoint: .zero, endPoint: CGPoint(x: 0, y: size.height * 0.10)
            )
        )
        // 벗겨진 벽지 조각
        for (x, y) in [(0.08, 0.18), (0.30, 0.10), (0.52, 0.16)] {
            var patch = Path()
            patch.move(to: point(x, y))
            patch.addLine(to: point(x + 0.06, y + 0.01))
            patch.addLine(to: point(x + 0.035, y + 0.09))
            patch.closeSubpath()
            fill(patch, bg.opacity(0.75))
        }
        // 가족사진 선반
        fill(rounded(rect(0.14, 0.30, 0.14, 0.02), 2), mid)
        fill(rounded(rect(0.165, 0.215, 0.09, 0.085), 2), mid.opacity(1))
        context.stroke(rounded(rect(0.165, 0.215, 0.09, 0.085), 2), with: .color(accent.opacity(0.4)), lineWidth: 1.5)
        // 소파
        fill(rounded(rect(0.33, 0.62, 0.36, 0.15), 12), mid)
        fill(rounded(rect(0.31, 0.56, 0.05, 0.21), 8), mid.opacity(0.9))
        fill(rounded(rect(0.66, 0.56, 0.05, 0.21), 8), mid.opacity(0.9))
        fill(rounded(rect(0.35, 0.575, 0.15, 0.06), 6), bg.opacity(0.5))
        fill(rounded(rect(0.51, 0.575, 0.15, 0.06), 6), bg.opacity(0.5))
        // TV — 정지된 뉴스의 푸른 빛
        fill(rounded(rect(0.72, 0.44, 0.19, 0.14), 3), Color.black.opacity(0.9))
        fill(rounded(rect(0.728, 0.448, 0.174, 0.124), 2), Color(hex: "#3E5A6E").opacity(0.9))
        glow(at: point(0.815, 0.51), radius: 0.16, color: Color(hex: "#6E9AB8"), opacity: 0.30)
        fill(rounded(rect(0.79, 0.58, 0.05, 0.05), 2), mid)
        // 낮은 탁자와 일기장
        fill(rounded(rect(0.30, 0.83, 0.24, 0.025), 2), mid.opacity(0.9))
        fill(rounded(rect(0.35, 0.80, 0.07, 0.035), 2), Theme.paper.opacity(0.55))
        // 캐비닛
        fill(rounded(rect(0.05, 0.70, 0.16, 0.20), 3), mid.opacity(0.95))
        fill(rect(0.128, 0.72, 0.004, 0.16).path, bg)
        fill(Path(ellipseIn: rect(0.115, 0.79, 0.015, 0.02)), accent.opacity(0.7))
    }

    // MARK: - Scene 3. 기록 보관실

    func drawArchive() {
        fillBase()
        // 형광등 두 줄
        for x in [0.22, 0.62] {
            fill(rounded(rect(x, 0.045, 0.18, 0.018), 3), Color(hex: "#D9EDF0").opacity(0.85))
            glow(at: point(x + 0.09, 0.06), radius: 0.28, color: accent, opacity: 0.14)
        }
        // 서류 캐비닛 열
        for i in 0..<3 {
            let x = 0.06 + Double(i) * 0.13
            fill(rounded(rect(x, 0.30, 0.11, 0.52), 2), mid.opacity(0.9))
            for row in 0..<4 {
                let y = 0.33 + Double(row) * 0.12
                fill(rounded(rect(x + 0.01, y, 0.09, 0.09), 1), bg.opacity(0.6))
                fill(rounded(rect(x + 0.035, y + 0.04, 0.04, 0.008), 1), accent.opacity(0.35))
            }
        }
        // CRT 모니터 책상
        fill(rounded(rect(0.62, 0.55, 0.30, 0.025), 2), mid)
        fill(rounded(rect(0.66, 0.30, 0.20, 0.25), 4), Color.black.opacity(0.95))
        fill(rounded(rect(0.675, 0.32, 0.17, 0.19), 3), Color(hex: "#59818F").opacity(0.85))
        glow(at: point(0.76, 0.41), radius: 0.20, color: accent, opacity: 0.30)
        // 스캔라인
        for row in 0..<6 {
            fill(rect(0.675, 0.33 + Double(row) * 0.03, 0.17, 0.004).path, Color.black.opacity(0.35))
        }
        // 흩어진 서류 더미
        for (x, y, rot) in [(0.36, 0.68, -0.06), (0.44, 0.72, 0.04), (0.33, 0.76, 0.02)] {
            var transform = CGAffineTransform(translationX: x * size.width, y: y * size.height)
            transform = transform.rotated(by: rot)
            let paper = Path(roundedRect: CGRect(x: 0, y: 0, width: 0.10 * size.width, height: 0.055 * size.height), cornerRadius: 1)
            fill(paper.applying(transform), Theme.paper.opacity(0.6))
        }
    }

    // MARK: - Scene 4. 오빠의 방

    func drawBedroom() {
        fillBase()
        // 스탠드 조명 — 유일한 광원
        fill(rect(0.475, 0.36, 0.008, 0.22).path, mid)
        var shade = Path()
        shade.move(to: point(0.44, 0.36))
        shade.addLine(to: point(0.52, 0.36))
        shade.addLine(to: point(0.505, 0.30))
        shade.addLine(to: point(0.455, 0.30))
        shade.closeSubpath()
        fill(shade, accent.opacity(0.9))
        glow(at: point(0.48, 0.40), radius: 0.36, color: accent, opacity: 0.30)
        // 빛의 원뿔
        var cone = Path()
        cone.move(to: point(0.48, 0.37))
        cone.addLine(to: point(0.33, 0.62))
        cone.addLine(to: point(0.63, 0.62))
        cone.closeSubpath()
        fill(cone, accent.opacity(0.07))
        // 책상 — 강박적으로 평행하게 놓인 물건들
        fill(rounded(rect(0.28, 0.58, 0.44, 0.025), 2), mid)
        fill(rect(0.30, 0.605, 0.015, 0.20).path, mid.opacity(0.8))
        fill(rect(0.685, 0.605, 0.015, 0.20).path, mid.opacity(0.8))
        fill(rounded(rect(0.33, 0.525, 0.13, 0.055), 2), Color(hex: "#2E3438"))
        fill(rounded(rect(0.50, 0.545, 0.08, 0.035), 1), Theme.paper.opacity(0.5))
        fill(rounded(rect(0.60, 0.545, 0.06, 0.035), 1), Theme.paper.opacity(0.4))
        // 옷장 (왼쪽)
        fill(rounded(rect(0.06, 0.34, 0.20, 0.48), 3), mid.opacity(0.95))
        fill(rect(0.155, 0.36, 0.004, 0.44).path, bg)
        fill(Path(ellipseIn: rect(0.135, 0.56, 0.012, 0.018)), accent.opacity(0.7))
        fill(Path(ellipseIn: rect(0.168, 0.56, 0.012, 0.018)), accent.opacity(0.7))
        // 자격증 액자들 (오른쪽 벽)
        for (x, y) in [(0.70, 0.26), (0.79, 0.26), (0.745, 0.36)] {
            fill(rounded(rect(x, y, 0.075, 0.075), 2), mid)
            context.stroke(rounded(rect(x, y, 0.075, 0.075), 2), with: .color(accent.opacity(0.35)), lineWidth: 1)
            fill(rounded(rect(x + 0.012, y + 0.012, 0.05, 0.05), 1), Theme.paper.opacity(0.35))
        }
        // 책장 (오른쪽 아래 — 회전문)
        fill(rounded(rect(0.80, 0.55, 0.16, 0.30), 2), mid.opacity(0.9))
        for row in 0..<3 {
            fill(rect(0.81, 0.60 + Double(row) * 0.08, 0.14, 0.005).path, bg.opacity(0.8))
        }
    }

    // MARK: - Scene 5. 심판의 방

    func drawJudgement() {
        // 거의 완전한 어둠
        fill(Path(CGRect(origin: .zero, size: size)), Color(hex: "#0A0507"))
        // 위에서 떨어지는 단일 스포트라이트
        var beam = Path()
        beam.move(to: point(0.46, 0))
        beam.addLine(to: point(0.54, 0))
        beam.addLine(to: point(0.70, 0.86))
        beam.addLine(to: point(0.30, 0.86))
        beam.closeSubpath()
        context.fill(
            beam,
            with: .linearGradient(
                Gradient(colors: [accent.opacity(0.30), accent.opacity(0.04)]),
                startPoint: .zero, endPoint: CGPoint(x: 0, y: size.height * 0.86)
            )
        )
        glow(at: point(0.5, 0.62), radius: 0.30, color: accent, opacity: 0.18)
        // 빛의 바닥 원
        fill(Path(ellipseIn: rect(0.30, 0.80, 0.40, 0.09)), accent.opacity(0.10))
        // 저울 실루엣
        fill(rect(0.497, 0.42, 0.006, 0.40).path, Theme.ink.opacity(0.35))
        fill(rounded(rect(0.36, 0.44, 0.28, 0.008), 2), Theme.ink.opacity(0.4))
        fill(Path(ellipseIn: rect(0.335, 0.50, 0.09, 0.02)), Theme.ink.opacity(0.35))
        fill(Path(ellipseIn: rect(0.575, 0.50, 0.09, 0.02)), Theme.ink.opacity(0.35))
        fill(rect(0.38, 0.448, 0.002, 0.06).path, Theme.ink.opacity(0.3))
        fill(rect(0.42, 0.448, 0.002, 0.06).path, Theme.ink.opacity(0.3))
        fill(rect(0.578, 0.448, 0.002, 0.06).path, Theme.ink.opacity(0.3))
        fill(rect(0.618, 0.448, 0.002, 0.06).path, Theme.ink.opacity(0.3))
        fill(Path(ellipseIn: rect(0.34, 0.82, 0.32, 0.04)), Color.black.opacity(0.5))
    }

    // MARK: - Scene 6. 마지막 방

    func drawLastRoom() {
        // 그림자 없는 순백 — 유일하게 밝은 공간
        context.fill(
            Path(CGRect(origin: .zero, size: size)),
            with: .linearGradient(
                Gradient(colors: [Color(hex: "#F7F6F3"), Color(hex: "#E8E6E1")]),
                startPoint: .zero, endPoint: CGPoint(x: 0, y: size.height)
            )
        )
        // 아주 옅은 바닥 경계
        fill(rect(0, 0.78, 1, 0.003).path, Color(hex: "#C9C6BF").opacity(0.6))
        // 벤치
        fill(rounded(rect(0.34, 0.66, 0.32, 0.028), 3), Color(hex: "#B9B5AC"))
        fill(rect(0.37, 0.688, 0.014, 0.10).path, Color(hex: "#A9A59C"))
        fill(rect(0.616, 0.688, 0.014, 0.10).path, Color(hex: "#A9A59C"))
        // 벤치 위 — 카드와 사진 (아주 작게)
        fill(rounded(rect(0.43, 0.635, 0.045, 0.028), 1), Color.white)
        fill(rounded(rect(0.52, 0.638, 0.04, 0.025), 1), Color(hex: "#D9D2C4"))
        // 벤치의 옅은 그림자 (그림자 없는 방의 유일한 흔적)
        fill(Path(ellipseIn: rect(0.33, 0.785, 0.34, 0.02)), Color(hex: "#D5D2CB").opacity(0.7))
    }
}

private extension CGRect {
    var path: Path { Path(self) }
}

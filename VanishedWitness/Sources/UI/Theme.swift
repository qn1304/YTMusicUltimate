import SwiftUI

/// 게임 전체 디자인 토큰 — Pretendard 타이포그래피와 색.
/// Pretendard가 번들에 없으면 시스템 폰트로 자동 폴백한다
/// (Resources/Fonts/README.md 참고 — 상용 빌드에는 반드시 포함).
enum Theme {
    // MARK: - 색

    /// 기본 배경 — 깊은 웜 블랙
    static let background = Color(hex: "#14110D")
    /// 표면(카드·패널)
    static let surface = Color(hex: "#201B15")
    static let surfaceRaised = Color(hex: "#2A241C")
    /// 본문 잉크
    static let ink = Color(hex: "#EAE5DB")
    /// 흐린 잉크 (보조 텍스트)
    static let inkDim = Color(hex: "#9B948A")
    /// 포인트 — 조문 조명의 금빛
    static let gold = Color(hex: "#C9A468")
    /// 경고·심판의 붉은색
    static let judgement = Color(hex: "#B33A3A")
    /// 종이 (방명록·편지·카드)
    static let paper = Color(hex: "#E8E2D4")
    static let paperInk = Color(hex: "#33291C")

    // MARK: - 타이포그래피

    enum Weight: String, CaseIterable {
        case regular = "Pretendard-Regular"
        case medium = "Pretendard-Medium"
        case semiBold = "Pretendard-SemiBold"
        case bold = "Pretendard-Bold"

        var systemWeight: Font.Weight {
            switch self {
            case .regular: return .regular
            case .medium: return .medium
            case .semiBold: return .semibold
            case .bold: return .bold
            }
        }
    }

    /// Pretendard 4종이 모두 설치되어 있는지 (앱 수명 동안 1회 판정)
    nonisolated(unsafe) private static let pretendardAvailable: Bool =
        Weight.allCases.allSatisfy { UIFont(name: $0.rawValue, size: 12) != nil }

    /// Dynamic Type을 존중하는 게임 폰트
    static func font(_ size: CGFloat, _ weight: Weight = .regular, relativeTo style: Font.TextStyle = .body) -> Font {
        if pretendardAvailable {
            return .custom(weight.rawValue, size: size, relativeTo: style)
        }
        return .system(size: size, weight: weight.systemWeight)
    }

    // 역할별 프리셋
    static var displayTitle: Font { font(34, .bold, relativeTo: .largeTitle) }
    static var sceneTitle: Font { font(22, .semiBold, relativeTo: .title2) }
    static var heading: Font { font(17, .semiBold, relativeTo: .headline) }
    static var body: Font { font(16, .regular, relativeTo: .body) }
    static var bodyMedium: Font { font(16, .medium, relativeTo: .body) }
    static var caption: Font { font(13, .regular, relativeTo: .caption) }
    static var subtitle: Font { font(18, .medium, relativeTo: .body) }

    /// 자막 폰트 — 설정의 자막 크기 반영
    static func subtitleFont(scale: SubtitleScale) -> Font {
        font(18 * scale.factor, .medium, relativeTo: .body)
    }
}

/// 은은한 프레스 반응이 있는 공용 버튼 스타일
struct PressableButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .opacity(configuration.isPressed ? 0.85 : 1)
            .animation(.easeOut(duration: 0.12), value: configuration.isPressed)
    }
}

/// 메뉴·다이얼로그의 기본 버튼
struct PrimaryButton: View {
    let title: String
    var subtitle: String? = nil
    var prominent = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 3) {
                Text(title)
                    .font(Theme.bodyMedium)
                    .foregroundStyle(prominent ? Theme.background : Theme.ink)
                if let subtitle {
                    Text(subtitle)
                        .font(Theme.caption)
                        .foregroundStyle(prominent ? Theme.background.opacity(0.7) : Theme.inkDim)
                }
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .background(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(prominent ? AnyShapeStyle(Theme.gold) : AnyShapeStyle(Theme.surfaceRaised))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .strokeBorder(Theme.gold.opacity(prominent ? 0 : 0.25), lineWidth: 1)
            )
        }
        .buttonStyle(PressableButtonStyle())
    }
}

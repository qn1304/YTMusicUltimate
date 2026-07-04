import SwiftUI

/// 크레딧 — 엔딩 후 자동 스크롤, 메뉴에서는 수동 열람.
/// 기획서의 원칙대로 축하 연출 없이 정적과 여백으로 마무리한다.
struct CreditsView: View {
    @Environment(GameEngine.self) private var engine
    /// true면 엔딩 흐름에서 진입 (끝나면 메뉴로 복귀)
    let fromEnding: Bool
    var onClose: (() -> Void)? = nil

    @State private var scrollOffset: CGFloat = 0

    private struct CreditSection: Identifiable {
        let id = UUID()
        let role: String
        let names: [String]
    }

    private let sections: [CreditSection] = [
        CreditSection(role: "원작·기획", names: ["「사라진 증인」 마스터 기획서"]),
        CreditSection(role: "시나리오·각색", names: ["사라진 증인 개발팀"]),
        CreditSection(role: "게임 디자인·프로그래밍", names: ["사라진 증인 개발팀"]),
        CreditSection(role: "아트 디렉션", names: ["절차적 렌더링 — 전 장면 원본 저작"]),
        CreditSection(role: "사운드 디자인", names: ["런타임 합성 사운드스케이프 — 원본 저작"]),
        CreditSection(role: "서체", names: ["Pretendard — 길형진 (orioncactus)", "SIL Open Font License 1.1"]),
        CreditSection(role: "그리고", names: ["그날 밤을 끝까지 살아낸 당신"])
    ]

    var body: some View {
        GeometryReader { geometry in
            ZStack {
                Color.black.ignoresSafeArea()

                VStack(spacing: 44) {
                    Text("사라진 증인")
                        .font(Theme.displayTitle)
                        .foregroundStyle(Theme.ink)
                    Text("당신은, 그날 밤을 다시 살아야 한다")
                        .font(Theme.caption)
                        .foregroundStyle(Theme.inkDim)
                        .padding(.bottom, 30)

                    ForEach(sections) { section in
                        VStack(spacing: 8) {
                            Text(section.role)
                                .font(Theme.font(12, .semiBold))
                                .foregroundStyle(Theme.gold.opacity(0.8))
                            ForEach(section.names, id: \.self) { name in
                                Text(name)
                                    .font(Theme.body)
                                    .foregroundStyle(Theme.ink.opacity(0.9))
                                    .multilineTextAlignment(.center)
                            }
                        }
                    }

                    Text("이 방을 나가도, 그날 밤은 끝나지 않아요.")
                        .font(Theme.font(15, .medium))
                        .foregroundStyle(Theme.inkDim)
                        .padding(.top, 40)
                        .padding(.bottom, 120)
                }
                .frame(maxWidth: .infinity)
                .offset(y: fromEnding ? geometry.size.height - scrollOffset : 0)
                .frame(maxHeight: fromEnding ? nil : .infinity)
                .modifier(ManualScrollIfNeeded(enabled: !fromEnding))
            }
            .onAppear {
                guard fromEnding else { return }
                withAnimation(.linear(duration: 36)) {
                    scrollOffset = geometry.size.height + 1200
                }
            }
            .contentShape(Rectangle())
            .onTapGesture {
                finish()
            }
            .task {
                guard fromEnding else { return }
                try? await Task.sleep(for: .seconds(38))
                finish()
            }
        }
        .statusBarHidden()
        .accessibilityHint(fromEnding ? "탭하면 크레딧을 건너뜁니다." : "탭하면 닫습니다.")
    }

    private func finish() {
        if fromEnding {
            engine.creditsFinished()
        } else {
            onClose?()
        }
    }
}

/// 메뉴에서 열람할 때만 스크롤 가능하게 감싼다
private struct ManualScrollIfNeeded: ViewModifier {
    let enabled: Bool

    func body(content: Content) -> some View {
        if enabled {
            ScrollView(showsIndicators: false) {
                content.padding(.vertical, 60)
            }
        } else {
            content
        }
    }
}

import SwiftUI

/// 엔딩 카드 — 마지막 방 벤치 위에 남겨진 소원의 카드.
/// 판결 방향에 따라 문구가 갈리지만, 정서적 방향은 '미완의 인정'으로 수렴한다.
struct EndingCardView: View {
    @Environment(GameEngine.self) private var engine
    @State private var revealed = false

    var body: some View {
        ZStack {
            // 순백의 방 위 아주 옅은 딤
            Color.black.opacity(0.15).ignoresSafeArea()

            VStack(spacing: 28) {
                if let ending = engine.currentEnding {
                    VStack(spacing: 22) {
                        Text(ending.cardText)
                            .font(Theme.font(18, .medium))
                            .foregroundStyle(Theme.paperInk)
                            .multilineTextAlignment(.center)
                            .lineSpacing(9)
                            .fixedSize(horizontal: false, vertical: true)

                        Rectangle()
                            .fill(Theme.paperInk.opacity(0.2))
                            .frame(width: 40, height: 1)

                        Text(engine.data.endings.commonCardSignature)
                            .font(Theme.font(14, .regular))
                            .foregroundStyle(Theme.paperInk.opacity(0.75))
                            .multilineTextAlignment(.center)
                            .lineSpacing(7)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .padding(.vertical, 44)
                    .padding(.horizontal, 32)
                    .frame(maxWidth: 420)
                    .background(
                        RoundedRectangle(cornerRadius: 4, style: .continuous)
                            .fill(Color(hex: "#F4F0E6"))
                            .shadow(color: .black.opacity(0.18), radius: 24, y: 10)
                    )
                    .rotationEffect(.degrees(revealed ? 0 : -1.5))
                    .scaleEffect(revealed ? 1 : 0.96)
                    .opacity(revealed ? 1 : 0)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel("카드: \(ending.cardText). \(engine.data.endings.commonCardSignature)")
                }

                Button {
                    engine.dismissEndingCard()
                } label: {
                    Text("카드를 내려놓는다")
                        .font(Theme.bodyMedium)
                        .foregroundStyle(Theme.paperInk.opacity(0.7))
                        .padding(.horizontal, 26)
                        .padding(.vertical, 12)
                        .background(Capsule().fill(Color.white.opacity(0.5)))
                }
                .buttonStyle(PressableButtonStyle())
                .opacity(revealed ? 1 : 0)
            }
            .padding(24)
        }
        .onAppear {
            withAnimation(.easeOut(duration: 1.6).delay(0.4)) {
                revealed = true
            }
        }
    }
}

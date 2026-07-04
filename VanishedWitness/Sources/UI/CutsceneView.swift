import SwiftUI

/// 컷씬 뷰 — 프롤로그·에필로그.
/// 암전 화면 중앙에 캡션이 한 줄씩 떠오르고, 탭으로 진행한다.
struct CutsceneView: View {
    @Environment(GameEngine.self) private var engine

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            if let line = engine.currentLine {
                Text(line.text)
                    .font(Theme.font(20 * engine.settings.subtitleScale.factor, .medium, relativeTo: .title3))
                    .foregroundStyle(Theme.ink)
                    .lineSpacing(9)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 44)
                    .frame(maxWidth: 640)
                    .transition(.opacity)
                    .id(line.text)
                    .accessibilityLabel(line.text)
            }

            VStack {
                Spacer()
                Image(systemName: "hand.tap")
                    .font(.system(size: 12))
                    .foregroundStyle(Theme.inkDim.opacity(engine.currentLine == nil ? 0 : 0.5))
                    .padding(.bottom, 40)
            }
        }
        .contentShape(Rectangle())
        .onTapGesture {
            engine.advanceLine()
        }
        .animation(.easeInOut(duration: 0.6), value: engine.currentLine)
        .statusBarHidden()
        .accessibilityHint("탭하면 다음으로 진행합니다.")
    }
}

/// 엔딩의 마지막 문장 — 판결과 무관하게 동일하다.
/// "이 방을 나가도, 그날 밤은 끝나지 않아요."
struct FinalLineView: View {
    @Environment(GameEngine.self) private var engine
    @State private var visible = false

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            VStack(spacing: 26) {
                Text(engine.data.endings.finalLine)
                    .font(Theme.font(22, .semiBold, relativeTo: .title2))
                    .foregroundStyle(Theme.ink)
                    .multilineTextAlignment(.center)
                    .lineSpacing(8)
                    .padding(.horizontal, 40)
                    .opacity(visible ? 1 : 0)

                if let ending = engine.currentEnding {
                    Text(ending.afterText)
                        .font(Theme.caption)
                        .foregroundStyle(Theme.inkDim)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 48)
                        .opacity(visible ? 0.8 : 0)
                }
            }
        }
        .contentShape(Rectangle())
        .onTapGesture {
            guard visible else { return }
            engine.finalLineTapped()
        }
        .onAppear {
            withAnimation(.easeIn(duration: 2.4)) {
                visible = true
            }
        }
        .statusBarHidden()
        .accessibilityLabel(engine.data.endings.finalLine)
        .accessibilityHint("탭하면 크레딧으로 넘어갑니다.")
    }
}

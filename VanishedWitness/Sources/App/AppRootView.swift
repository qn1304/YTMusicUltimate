import SwiftUI

/// 게임 단계(GamePhase)에 따라 루트 화면을 전환한다.
struct AppRootView: View {
    @Environment(GameEngine.self) private var engine

    var body: some View {
        ZStack {
            switch engine.phase {
            case .menu:
                MainMenuView()
                    .transition(.opacity)
            case .cutscene:
                CutsceneView()
                    .transition(.opacity)
            case .playing:
                GamePlayView()
                    .transition(.opacity)
            case .finalLine:
                FinalLineView()
                    .transition(.opacity)
            case .credits:
                CreditsView(fromEnding: true)
                    .transition(.opacity)
            }
        }
        .animation(.easeInOut(duration: 0.8), value: engine.phase)
        .background(Theme.background.ignoresSafeArea())
    }
}

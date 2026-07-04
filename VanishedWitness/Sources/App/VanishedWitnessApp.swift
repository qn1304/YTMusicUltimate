import SwiftUI

/// 사라진 증인 — 앱 진입점.
/// 게임 데이터를 로드해 엔진을 구성하고, 백그라운드 전환 시 오토세이브한다.
@main
struct VanishedWitnessApp: App {
    @State private var engine: GameEngine?
    @State private var loadError: String?
    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        WindowGroup {
            Group {
                if let engine {
                    AppRootView()
                        .environment(engine)
                } else if let loadError {
                    DataLoadErrorView(message: loadError)
                } else {
                    Theme.background.ignoresSafeArea()
                }
            }
            .preferredColorScheme(.dark)
            .task {
                guard engine == nil else { return }
                do {
                    let data = try GameDataStore()
                    engine = GameEngine(data: data, settings: SettingsStore())
                } catch {
                    loadError = error.localizedDescription
                }
            }
            .onChange(of: scenePhase) { _, newPhase in
                if newPhase == .background || newPhase == .inactive {
                    engine?.autosaveNow()
                }
            }
        }
    }
}

/// 게임 데이터 로드 실패 화면 (번들 손상 등 예외 상황의 최후 방어선)
private struct DataLoadErrorView: View {
    let message: String

    var body: some View {
        ZStack {
            Theme.background.ignoresSafeArea()
            VStack(spacing: 14) {
                Image(systemName: "exclamationmark.triangle")
                    .font(.system(size: 34, weight: .light))
                    .foregroundStyle(Theme.judgement)
                Text("게임을 불러올 수 없습니다")
                    .font(Theme.sceneTitle)
                    .foregroundStyle(Theme.ink)
                Text(message)
                    .font(Theme.caption)
                    .foregroundStyle(Theme.inkDim)
                    .multilineTextAlignment(.center)
                Text("앱을 삭제 후 다시 설치해 주세요. 문제가 계속되면 스토어 페이지의 지원 링크로 알려주세요.")
                    .font(Theme.caption)
                    .foregroundStyle(Theme.inkDim)
                    .multilineTextAlignment(.center)
            }
            .padding(40)
        }
    }
}

import Foundation

/// 메인 메뉴 화면 상태.
/// 세이브 요약(이어하기 버튼 문구)과 새 게임 덮어쓰기 확인 흐름을 담당한다.
@MainActor
@Observable
final class MenuViewModel {
    private(set) var saveSummary: SaveSummary?
    var showOverwriteConfirm = false
    var showSettings = false
    var showAchievements = false
    var showCredits = false

    struct SaveSummary {
        let sceneTitle: String
        let playtime: String
        let savedAt: String
    }

    /// 메뉴 표시 시마다 세이브 상태를 다시 읽는다
    func refresh(data: GameDataStore) {
        guard let save = SaveManager.loadSave(),
              let scene = data.scene(id: save.sceneId) else {
            saveSummary = nil
            return
        }
        saveSummary = SaveSummary(
            sceneTitle: "Scene \(scene.index) · \(scene.title)",
            playtime: PlaytimeFormatter.playtime(save.playSeconds),
            savedAt: PlaytimeFormatter.savedAt(save.savedAt)
        )
    }

    /// 새 게임 — 세이브가 있으면 확인을 거친다
    func requestNewGame(engine: GameEngine) {
        if saveSummary != nil {
            showOverwriteConfirm = true
        } else {
            engine.startNewGame()
        }
    }
}

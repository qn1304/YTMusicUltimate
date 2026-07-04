import Foundation

/// 업적 시스템. 해금 상태는 MetaState로 영속되며 새 게임과 무관하게 유지된다.
@MainActor
@Observable
final class AchievementManager {
    private(set) var meta: MetaState
    private let definitions: [AchievementDefinition]

    /// 방금 해금되어 토스트로 표시할 업적 큐
    private(set) var pendingToasts: [AchievementDefinition] = []

    init(definitions: [AchievementDefinition]) {
        self.definitions = definitions
        self.meta = SaveManager.loadMeta()
    }

    var all: [AchievementDefinition] { definitions }

    func isUnlocked(_ id: String) -> Bool {
        meta.achievements[id] != nil
    }

    func unlockedDate(_ id: String) -> Date? {
        meta.achievements[id]
    }

    func unlock(_ id: String) {
        guard meta.achievements[id] == nil,
              let definition = definitions.first(where: { $0.id == id }) else { return }
        meta.achievements[id] = .now
        SaveManager.write(meta)
        pendingToasts.append(definition)
    }

    func consumeToast() -> AchievementDefinition? {
        pendingToasts.isEmpty ? nil : pendingToasts.removeFirst()
    }

    /// 엔딩 도달 시 판결 관련 업적 일괄 처리
    func recordEnding(verdict: Verdict, hintsUsed: Int) {
        let endingId = verdict == .knew ? "verdictA" : "verdictB"
        meta.seenEndings.insert(endingId)
        meta.completions += 1
        SaveManager.write(meta)

        unlock(verdict == .knew ? "weight_of_truth" : "unanswered")
        if meta.seenEndings.contains("verdictA") && meta.seenEndings.contains("verdictB") {
            unlock("both_nights")
        }
        if hintsUsed == 0 {
            unlock("alone_through_night")
        }
    }
}

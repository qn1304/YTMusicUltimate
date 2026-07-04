import Foundation

/// 3단계 힌트 시스템.
/// 단계는 순서대로만 열리며, 사용 내역은 세이브에 기록된다
/// ('홀로 견딘 밤' 업적 판정과 이어하기 시 열람 단계 복원에 사용).
@MainActor
struct HintManager {
    private let hints: [String: PuzzleHints]

    init(hints: [String: PuzzleHints]) {
        self.hints = hints
    }

    func tierCount(for puzzleId: String) -> Int {
        hints[puzzleId]?.tiers.count ?? 0
    }

    /// 현재까지 열람한 힌트들 (세이브 상태 기준)
    func revealedTiers(for puzzleId: String, save: SaveState) -> [String] {
        guard let entries = hints[puzzleId]?.tiers else { return [] }
        let seen = min(save.hintTiersSeen[puzzleId] ?? 0, entries.count)
        return Array(entries.prefix(seen))
    }

    /// 다음 단계 힌트를 연다. 세이브 상태를 갱신해 반환.
    func revealNext(for puzzleId: String, save: inout SaveState) -> String? {
        guard let entries = hints[puzzleId]?.tiers else { return nil }
        let seen = save.hintTiersSeen[puzzleId] ?? 0
        guard seen < entries.count else { return nil }
        save.hintTiersSeen[puzzleId] = seen + 1
        save.hintsUsed += 1
        return entries[seen]
    }
}

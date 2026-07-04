import Foundation

/// 판결 방향 — Scene 5 저울의 최종 기울기
enum Verdict: String, Codable, Sendable {
    case knew      // 나는 그때 알고 있었다 (판결 A)
    case unsure    // 나는 확신이 없었다 (판결 B)
}

/// 게임 진행 세이브 상태. JSON으로 직렬화되어 Documents에 저장된다.
struct SaveState: Codable, Sendable, Equatable {
    /// 세이브 포맷 버전 (마이그레이션 대비)
    var formatVersion: Int = 1
    /// 현재 공간 id
    var sceneId: String = "scene1"
    /// 진행 플래그
    var flags: Set<String> = []
    /// 해결한 퍼즐 id
    var solvedPuzzles: Set<String> = []
    /// 획득한 증거 아이템 id (획득 순서 유지)
    var inventory: [String] = []
    /// 내려진 판결 (Scene 5 이후)
    var verdict: Verdict?
    /// 사용한 힌트 수 (퍼즐별 단계 합)
    var hintsUsed: Int = 0
    /// 퍼즐별로 열람한 힌트 단계 수
    var hintTiersSeen: [String: Int] = [:]
    /// 프롤로그를 봤는지
    var prologueSeen: Bool = false
    /// 누적 플레이 시간(초)
    var playSeconds: Double = 0
    /// 마지막 저장 시각
    var savedAt: Date = .now

    var hasEvidence: Bool { !inventory.isEmpty }
}

/// 세이브 파일과 무관하게 기기에 남는 메타 진행 상태 (업적, 본 엔딩)
struct MetaState: Codable, Sendable, Equatable {
    var formatVersion: Int = 1
    /// 해금한 업적 id → 해금 시각
    var achievements: [String: Date] = [:]
    /// 경험한 엔딩 (verdictA / verdictB)
    var seenEndings: Set<String> = []
    /// 엔딩까지 도달한 총 횟수
    var completions: Int = 0
}

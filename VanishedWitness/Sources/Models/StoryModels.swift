import Foundation

/// dialogue.json 루트 — 프롤로그·에필로그 컷씬
struct DialogueFile: Decodable, Sendable {
    let version: Int
    let cutscenes: [CutsceneDefinition]
}

struct CutsceneDefinition: Decodable, Identifiable, Sendable {
    let id: String
    let title: String
    let steps: [ScriptStep]
}

/// endings.json 루트 — 판결에 따른 2갈래 엔딩 카드
struct EndingsFile: Decodable, Sendable {
    let version: Int
    let endings: [EndingDefinition]
    /// 어느 판결이든 카드 하단에 함께 적히는 소원의 문장
    let commonCardSignature: String
    /// 어느 쪽이든 마지막 문장은 동일하다 — 기획서 7장
    let finalLine: String
}

struct EndingDefinition: Decodable, Identifiable, Sendable {
    let id: String
    let verdict: String
    let title: String
    let cardText: String
    let afterText: String
}

/// hints.json 루트 — 퍼즐별 3단계 힌트
struct HintsFile: Decodable, Sendable {
    let version: Int
    let hints: [PuzzleHints]
}

struct PuzzleHints: Decodable, Sendable {
    let puzzleId: String
    let tiers: [String]
}

/// achievements.json 루트
struct AchievementsFile: Decodable, Sendable {
    let version: Int
    let achievements: [AchievementDefinition]
}

struct AchievementDefinition: Decodable, Identifiable, Sendable {
    let id: String
    let title: String
    let detail: String
    /// true면 해금 전 목록에서 내용을 가린다 (스포일러 방지)
    let hidden: Bool
}

/// 증거 아이템 표시 정보 (인벤토리)
struct EvidenceItem: Identifiable, Sendable, Equatable {
    let id: String
    let name: String
    let detail: String

    static let catalog: [String: EvidenceItem] = [
        "diary_copy": EvidenceItem(
            id: "diary_copy",
            name: "일기장 사본",
            detail: "「잘못 본 걸 수도 있다. 잘못 본 거다.」 ─ 이틀 뒤에 적힌, 열아홉 살의 글씨."
        ),
        "statement_copy": EvidenceItem(
            id: "statement_copy",
            name: "진술서 사본",
            detail: "「11시 23분, 배전함 앞의 젊은 남자. 참고인: 정하준 ─ 확인 불요 처리.」 붉은 밑줄."
        ),
        "letter_copy": EvidenceItem(
            id: "letter_copy",
            name: "편지 사본",
            detail: "「네가 말 안 해준 거, 알고 있어.」 ─ 부치지 못한 오빠의 글씨."
        )
    ]
}

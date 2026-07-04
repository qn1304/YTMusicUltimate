import Foundation

/// puzzles.json 루트
struct PuzzlesFile: Decodable, Sendable {
    let version: Int
    let puzzles: [PuzzleDefinition]
}

/// 퍼즐 검증 엔진 종류 — 재사용 가능한 6종
enum PuzzleEngineKind: String, Decodable, Sendable {
    case search     // 목록 탐색·발견 (방명록)
    case codeLock   // 숫자 코드 자물쇠 (거실 캐비닛)
    case matching   // 항목 쌍 대응 (진술 대조)
    case keypad     // 단서 조합 암호 (서류 캐비닛)
    case dial       // 링 조합 문장 (편지 다이얼)
    case verdict    // 정답 없는 저울 판결 (심판의 방)
}

/// 데이터 주도 퍼즐 정의. 엔진 종류에 해당하는 구성 하나만 non-nil이다.
struct PuzzleDefinition: Decodable, Identifiable, Sendable {
    let id: String
    let sceneId: String
    let engine: PuzzleEngineKind
    let title: String
    let prompt: String
    let search: SearchConfig?
    let codeLock: CodeLockConfig?
    let matching: MatchingConfig?
    let keypad: KeypadConfig?
    let dial: DialConfig?
    let verdict: VerdictConfig?
    let successScript: [ScriptStep]
    /// false면 해결 전에 닫을 수 없다 (심판의 방)
    let cancelable: Bool
}

// MARK: - 엔진별 구성

struct SearchConfig: Decodable, Sendable {
    struct Page: Decodable, Sendable {
        let label: String
        let entries: [Entry]
    }
    struct Entry: Decodable, Identifiable, Sendable {
        let id: String
        let name: String
        let message: String
    }
    let pages: [Page]
    let targetEntryId: String
    let wrongPickText: String
}

struct CodeLockConfig: Decodable, Sendable {
    let length: Int
    let answer: String
    let keypadHint: String
    let wrongText: String
    /// 이 플래그들이 모두 서 있어야 입력 가능 (단서를 먼저 보게 강제)
    let requiredFlags: [String]?
    let missingFlagText: String?
}

struct MatchingConfig: Decodable, Sendable {
    struct Item: Decodable, Identifiable, Sendable {
        let id: String
        let text: String
    }
    let leftTitle: String
    let rightTitle: String
    let left: [Item]
    let right: [Item]
    /// 정답 쌍 — [leftId, rightId]
    let pairs: [[String]]
    let wrongText: String
}

struct KeypadConfig: Decodable, Sendable {
    let answer: String
    let maxLength: Int
    let wrongText: String
}

struct DialConfig: Decodable, Sendable {
    struct Ring: Decodable, Sendable {
        let options: [String]
    }
    let rings: [Ring]
    /// 링별 정답 인덱스
    let answer: [Int]
    let wrongText: String
}

struct VerdictConfig: Decodable, Sendable {
    struct Evidence: Decodable, Identifiable, Sendable {
        let id: String
        let name: String
        let detail: String
        /// 「알고 있었다」 쪽에 놓았을 때의 해석
        let leftReading: String
        /// 「확신이 없었다」 쪽에 놓았을 때의 해석
        let rightReading: String
    }
    let leftLabel: String
    let rightLabel: String
    let evidence: [Evidence]
    let confirmPrompt: String
    let tieBreakText: String
}

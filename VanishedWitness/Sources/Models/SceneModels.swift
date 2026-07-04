import Foundation

/// scenes.json 루트
struct ScenesFile: Decodable, Sendable {
    let version: Int
    let scenes: [SceneDefinition]
}

/// 하나의 공간(Scene) 정의 — 기획서 4장 '공간 구성'
struct SceneDefinition: Decodable, Identifiable, Sendable {
    let id: String
    let index: Int
    let title: String
    let subtitle: String
    let moodDescription: String
    let palette: ScenePalette
    let lightingPreset: LightingPreset
    let ambiencePreset: AmbiencePreset
    let artKey: SceneArtKey
    let parallaxIntensity: Double
    let entryScript: [ScriptStep]
    let hotspots: [HotspotDefinition]
    let exit: ExitDefinition
    let exitScript: [ScriptStep]
    let transitionStyle: TransitionStyle
}

/// 씬 색채 팔레트 (절차적 배경 아트와 조명 시스템이 공유)
struct ScenePalette: Decodable, Sendable {
    let background: String
    let midground: String
    let accent: String
    let fog: String
}

/// 절차적 배경 아트 종류 — SceneArt가 이 키로 장면을 그린다
enum SceneArtKey: String, Decodable, Sendable {
    case memorial      // 추모관
    case livingRoom    // 그날의 거실
    case archive       // 기록 보관실
    case bedroom       // 오빠의 방
    case judgement     // 심판의 방
    case lastRoom      // 마지막 방
}

/// 앰비언트 사운드 프리셋 (AudioDirector가 절차 합성 파라미터로 해석)
enum AmbiencePreset: String, Decodable, Sendable {
    case memorial      // 잔잔한 조문 음악 톤
    case livingRoom    // 노을녘의 낮은 웅웅거림
    case archive       // 형광등 험 + 종이 냄새 나는 정적
    case bedroom       // 아주 조용한 실내 톤
    case judgement     // 저음 심장박동
    case silence       // 완전한 정적
}

/// 상호작용 핫스팟
struct HotspotDefinition: Decodable, Identifiable, Sendable {
    let id: String
    let name: String
    let x: Double
    let y: Double
    let w: Double
    let h: Double
    let symbol: String
    let a11yHint: String
    /// 이 플래그가 서기 전에는 잠긴 상태 (nil이면 항상 사용 가능)
    let requiredFlag: String?
    /// 잠긴 상태에서 접근 시 표시할 독백
    let lockedPrompt: String?
    /// 조사 시 실행되는 스크립트 (퍼즐 핫스팟이면 nil 가능)
    let examineScript: [ScriptStep]?
    /// 재조사 시의 짧은 독백
    let repeatText: String?
    /// 이 핫스팟이 여는 퍼즐
    let puzzleId: String?
}

/// 씬 출구 정의
struct ExitDefinition: Decodable, Sendable {
    /// 출구가 활성화되는 플래그
    let requiredFlag: String
    /// 잠긴 상태에서 표시할 독백
    let lockedPrompt: String
    let name: String
    let x: Double
    let y: Double
}

import Foundation

/// 번들에 포함된 게임 데이터 JSON을 로딩·검증하는 저장소.
/// 앱 시작 시 1회 로드되며, 이후 모든 시스템이 이 스토어를 참조한다.
struct GameDataStore: Sendable {
    let scenes: [SceneDefinition]
    let puzzles: [String: PuzzleDefinition]
    let cutscenes: [String: CutsceneDefinition]
    let endings: EndingsFile
    let hints: [String: PuzzleHints]
    let achievements: [AchievementDefinition]

    enum LoadError: LocalizedError {
        case missingResource(String)
        case invalidReference(String)

        var errorDescription: String? {
            switch self {
            case .missingResource(let name):
                return "게임 데이터를 찾을 수 없습니다: \(name).json"
            case .invalidReference(let detail):
                return "게임 데이터 무결성 오류: \(detail)"
            }
        }
    }

    init(bundle: Bundle = .main) throws {
        let scenesFile: ScenesFile = try Self.load("scenes", from: bundle)
        let puzzlesFile: PuzzlesFile = try Self.load("puzzles", from: bundle)
        let dialogueFile: DialogueFile = try Self.load("dialogue", from: bundle)
        let endingsFile: EndingsFile = try Self.load("endings", from: bundle)
        let hintsFile: HintsFile = try Self.load("hints", from: bundle)
        let achievementsFile: AchievementsFile = try Self.load("achievements", from: bundle)

        scenes = scenesFile.scenes.sorted { $0.index < $1.index }
        puzzles = Dictionary(uniqueKeysWithValues: puzzlesFile.puzzles.map { ($0.id, $0) })
        cutscenes = Dictionary(uniqueKeysWithValues: dialogueFile.cutscenes.map { ($0.id, $0) })
        endings = endingsFile
        hints = Dictionary(uniqueKeysWithValues: hintsFile.hints.map { ($0.puzzleId, $0) })
        achievements = achievementsFile.achievements

        try validate()
    }

    func scene(id: String) -> SceneDefinition? {
        scenes.first { $0.id == id }
    }

    func ending(for verdict: Verdict) -> EndingDefinition? {
        endings.endings.first { $0.verdict == verdict.rawValue }
    }

    /// 씬·퍼즐 간 참조 무결성 검증 — 데이터 오류를 출시 전에 잡기 위한 방어선
    private func validate() throws {
        let sceneIds = Set(scenes.map(\.id))
        for scene in scenes {
            for hotspot in scene.hotspots {
                if let puzzleId = hotspot.puzzleId, puzzles[puzzleId] == nil {
                    throw LoadError.invalidReference("\(scene.id)/\(hotspot.id) → 없는 퍼즐 \(puzzleId)")
                }
            }
            for step in scene.exitScript {
                if case .transition(let to, _) = step, !sceneIds.contains(to) {
                    throw LoadError.invalidReference("\(scene.id) 출구 → 없는 씬 \(to)")
                }
            }
        }
        for puzzle in puzzles.values where !sceneIds.contains(puzzle.sceneId) {
            throw LoadError.invalidReference("퍼즐 \(puzzle.id) → 없는 씬 \(puzzle.sceneId)")
        }
    }

    private static func load<T: Decodable>(_ name: String, from bundle: Bundle) throws -> T {
        guard let url = bundle.url(forResource: name, withExtension: "json")
            ?? bundle.url(forResource: name, withExtension: "json", subdirectory: "GameData")
            ?? bundle.url(forResource: name, withExtension: "json", subdirectory: "Resources/GameData")
        else {
            throw LoadError.missingResource(name)
        }
        let data = try Data(contentsOf: url)
        return try JSONDecoder().decode(T.self, from: data)
    }
}

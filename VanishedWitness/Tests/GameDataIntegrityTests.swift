import XCTest
@testable import VanishedWitness

/// 게임 데이터(JSON) 무결성 테스트.
/// 콘텐츠는 전부 데이터 주도이므로, 참조 오류·정답 불일치를 출시 전에 여기서 잡는다.
final class GameDataIntegrityTests: XCTestCase {
    private static let gameDataURL: URL = {
        // Tests/GameDataIntegrityTests.swift → VanishedWitness/Resources/GameData
        URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()   // Tests/
            .deletingLastPathComponent()   // VanishedWitness/
            .appendingPathComponent("Resources/GameData")
    }()

    private func load<T: Decodable>(_ name: String, as type: T.Type) throws -> T {
        let url = Self.gameDataURL.appendingPathComponent("\(name).json")
        let data = try Data(contentsOf: url)
        return try JSONDecoder().decode(T.self, from: data)
    }

    // MARK: - 씬

    func testScenesDecodeWithValidReferences() throws {
        let scenes = try load("scenes", as: ScenesFile.self).scenes
        let puzzles = try load("puzzles", as: PuzzlesFile.self).puzzles
        let puzzleIds = Set(puzzles.map(\.id))
        let sceneIds = Set(scenes.map(\.id))

        XCTAssertEqual(scenes.count, 6, "기획서의 6개 공간이 모두 있어야 한다")
        XCTAssertEqual(scenes.map(\.index).sorted(), [1, 2, 3, 4, 5, 6])

        for scene in scenes {
            for hotspot in scene.hotspots {
                if let puzzleId = hotspot.puzzleId {
                    XCTAssertTrue(puzzleIds.contains(puzzleId), "\(scene.id)/\(hotspot.id) → 없는 퍼즐 \(puzzleId)")
                }
                XCTAssertFalse(hotspot.name.isEmpty)
                XCTAssertTrue((0...1).contains(hotspot.x) && (0...1).contains(hotspot.y))
            }
            for step in scene.exitScript {
                if case .transition(let to, _) = step {
                    XCTAssertTrue(sceneIds.contains(to), "\(scene.id) 출구 → 없는 씬 \(to)")
                }
            }
        }
    }

    func testSceneChainReachesEnding() throws {
        // Scene 1부터 전환을 따라가면 반드시 Scene 6에 도달해야 한다
        let scenes = try load("scenes", as: ScenesFile.self).scenes
        var currentId = "scene1"
        var visited: Set<String> = []
        while let scene = scenes.first(where: { $0.id == currentId }) {
            XCTAssertTrue(visited.insert(currentId).inserted, "씬 순환 발견: \(currentId)")
            let next = scene.exitScript.compactMap { step -> String? in
                if case .transition(let to, _) = step { return to }
                return nil
            }.first
            guard let next else { break }
            currentId = next
        }
        XCTAssertEqual(currentId, "scene6", "전환 사슬의 끝은 마지막 방이어야 한다")
        XCTAssertTrue(
            scenes.first { $0.id == "scene6" }!.exitScript.contains { step in
                if case .ending = step { return true }
                return false
            },
            "마지막 방 출구는 엔딩으로 이어져야 한다"
        )
    }

    // MARK: - 퍼즐

    func testPuzzleConfigsAreConsistent() throws {
        let puzzles = try load("puzzles", as: PuzzlesFile.self).puzzles
        XCTAssertEqual(puzzles.count, 6)

        for puzzle in puzzles {
            switch puzzle.engine {
            case .search:
                let config = try XCTUnwrap(puzzle.search, "\(puzzle.id): search 구성 누락")
                let allEntryIds = config.pages.flatMap(\.entries).map(\.id)
                XCTAssertTrue(allEntryIds.contains(config.targetEntryId), "\(puzzle.id): 목표 항목이 페이지에 없다")
                XCTAssertEqual(allEntryIds.count, Set(allEntryIds).count, "\(puzzle.id): 항목 id 중복")
            case .codeLock:
                let config = try XCTUnwrap(puzzle.codeLock)
                XCTAssertEqual(config.answer.count, config.length)
                XCTAssertTrue(config.answer.allSatisfy(\.isNumber))
            case .keypad:
                let config = try XCTUnwrap(puzzle.keypad)
                XCTAssertEqual(config.answer.count, config.maxLength)
                XCTAssertTrue(config.answer.allSatisfy(\.isNumber))
            case .matching:
                let config = try XCTUnwrap(puzzle.matching)
                let leftIds = Set(config.left.map(\.id))
                let rightIds = Set(config.right.map(\.id))
                XCTAssertEqual(config.pairs.count, config.left.count, "모든 왼쪽 항목에 짝이 있어야 한다")
                for pair in config.pairs {
                    XCTAssertEqual(pair.count, 2)
                    XCTAssertTrue(leftIds.contains(pair[0]), "\(puzzle.id): 없는 왼쪽 id \(pair[0])")
                    XCTAssertTrue(rightIds.contains(pair[1]), "\(puzzle.id): 없는 오른쪽 id \(pair[1])")
                }
            case .dial:
                let config = try XCTUnwrap(puzzle.dial)
                XCTAssertEqual(config.answer.count, config.rings.count)
                for (ring, answerIndex) in zip(config.rings, config.answer) {
                    XCTAssertTrue(ring.options.indices.contains(answerIndex), "\(puzzle.id): 정답 인덱스 범위 초과")
                }
            case .verdict:
                let config = try XCTUnwrap(puzzle.verdict)
                XCTAssertEqual(config.evidence.count, 3, "저울 증거는 세 갈래의 기록이어야 한다")
                XCTAssertFalse(puzzle.cancelable, "심판의 방은 해결 전에 닫을 수 없어야 한다")
            }
        }
    }

    func testVerdictEvidenceMatchesInventoryCatalog() throws {
        // 저울에 올리는 증거는 실제 수집 아이템과 일치해야 한다
        let puzzles = try load("puzzles", as: PuzzlesFile.self).puzzles
        let verdict = try XCTUnwrap(puzzles.first { $0.engine == .verdict }?.verdict)
        for evidence in verdict.evidence {
            XCTAssertNotNil(EvidenceItem.catalog[evidence.id], "카탈로그에 없는 증거: \(evidence.id)")
        }

        // 수집(item 스텝)되는 아이템이 저울 증거를 전부 커버해야 한다
        var givenItems: Set<String> = []
        for puzzle in puzzles {
            for step in puzzle.successScript {
                if case .item(let give) = step { givenItems.insert(give) }
            }
        }
        for evidence in verdict.evidence {
            XCTAssertTrue(givenItems.contains(evidence.id), "획득 경로가 없는 증거: \(evidence.id)")
        }
    }

    // MARK: - 힌트·업적·엔딩

    func testHintsCoverEveryPuzzle() throws {
        let puzzles = try load("puzzles", as: PuzzlesFile.self).puzzles
        let hints = try load("hints", as: HintsFile.self).hints
        let hintIds = Set(hints.map(\.puzzleId))
        for puzzle in puzzles {
            XCTAssertTrue(hintIds.contains(puzzle.id), "힌트 없는 퍼즐: \(puzzle.id)")
        }
        for entry in hints {
            XCTAssertEqual(entry.tiers.count, 3, "\(entry.puzzleId): 힌트는 3단계여야 한다")
        }
    }

    func testAchievementsReferencedInContentExist() throws {
        let achievements = try load("achievements", as: AchievementsFile.self).achievements
        let ids = Set(achievements.map(\.id))
        let scenes = try load("scenes", as: ScenesFile.self).scenes
        let puzzles = try load("puzzles", as: PuzzlesFile.self).puzzles

        var referenced: Set<String> = []
        let allSteps = scenes.flatMap { $0.entryScript + $0.exitScript + $0.hotspots.flatMap { $0.examineScript ?? [] } }
            + puzzles.flatMap(\.successScript)
        for step in allSteps {
            if case .achievement(let id) = step { referenced.insert(id) }
        }
        for id in referenced {
            XCTAssertTrue(ids.contains(id), "정의되지 않은 업적 참조: \(id)")
        }
        // 판결 관련 업적은 코드(recordEnding)에서 해금된다
        for required in ["weight_of_truth", "unanswered", "both_nights", "alone_through_night"] {
            XCTAssertTrue(ids.contains(required))
        }
    }

    func testEndingsCoverBothVerdicts() throws {
        let endings = try load("endings", as: EndingsFile.self)
        XCTAssertNotNil(endings.endings.first { $0.verdict == Verdict.knew.rawValue })
        XCTAssertNotNil(endings.endings.first { $0.verdict == Verdict.unsure.rawValue })
        XCTAssertFalse(endings.finalLine.isEmpty)
        XCTAssertFalse(endings.commonCardSignature.isEmpty)
    }

    func testCutscenesExist() throws {
        let dialogue = try load("dialogue", as: DialogueFile.self)
        let ids = Set(dialogue.cutscenes.map(\.id))
        XCTAssertTrue(ids.contains("prologue"))
        XCTAssertTrue(ids.contains("epilogue"))
    }

    // MARK: - 세이브

    func testSaveStateRoundtrip() throws {
        var state = SaveState()
        state.sceneId = "scene3"
        state.flags = ["scene1_panel_open", "entered_scene2"]
        state.solvedPuzzles = ["guestbook_search"]
        state.inventory = ["diary_copy"]
        state.verdict = .knew
        state.hintsUsed = 2
        state.hintTiersSeen = ["livingroom_cabinet": 2]
        state.playSeconds = 1234

        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601

        let data = try encoder.encode(state)
        let restored = try decoder.decode(SaveState.self, from: data)
        XCTAssertEqual(restored, state)
    }

    func testUnknownScriptStepFailsLoudly() throws {
        let json = Data(#"[{"type": "explode"}]"#.utf8)
        XCTAssertThrowsError(try JSONDecoder().decode([ScriptStep].self, from: json))
    }
}

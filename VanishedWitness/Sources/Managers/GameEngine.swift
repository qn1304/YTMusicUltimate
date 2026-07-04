import SwiftUI

/// 게임 전체 흐름
enum GamePhase: Equatable {
    case menu
    /// 프롤로그·에필로그 컷씬
    case cutscene(id: String)
    case playing
    /// 엔딩의 마지막 문장 — "이 방을 나가도, 그날 밤은 끝나지 않아요."
    case finalLine
    case credits
}

/// 화면에 표시 중인 대사 한 줄
struct ScriptLine: Equatable {
    enum Kind: Equatable {
        case monologue              // 하은의 독백
        case voice(speaker: String) // 스피커 너머 소원의 음성
        case caption                // 컷씬 전면 캡션
    }
    let kind: Kind
    let text: String
}

/// 게임 엔진 — 진행 상태 머신이자 이벤트 스크립트 실행기.
/// 모든 연출(JSON 스크립트 스텝)은 이곳에서 순차 실행되며,
/// 대사 스텝은 플레이어의 탭을 기다리는 구조로 페이싱을 플레이어에게 맡긴다.
@MainActor
@Observable
final class GameEngine {
    // MARK: - 의존성
    let data: GameDataStore
    let settings: SettingsStore
    let achievements: AchievementManager
    @ObservationIgnored let audio = AudioDirector()
    @ObservationIgnored let haptics = HapticsManager()
    @ObservationIgnored private var hintManager: HintManager

    // MARK: - 상태
    private(set) var phase: GamePhase = .menu
    private(set) var save = SaveState()
    private(set) var currentLine: ScriptLine?
    private(set) var isScriptRunning = false
    private(set) var lightingPreset: LightingPreset = .blackout
    private(set) var activePuzzle: PuzzleDefinition?
    private(set) var endingCardVisible = false

    /// 전환 오버레이
    private(set) var transitionStyle: TransitionStyle = .fade
    private(set) var transitionActive = false

    @ObservationIgnored private var advanceContinuation: CheckedContinuation<Void, Never>?
    @ObservationIgnored private var scriptTask: Task<Void, Never>?

    // MARK: - 초기화

    init(data: GameDataStore, settings: SettingsStore) {
        self.data = data
        self.settings = settings
        self.achievements = AchievementManager(definitions: data.achievements)
        self.hintManager = HintManager(hints: data.hints)
        syncSettings()
    }

    /// 설정 변경을 오디오·햅틱에 반영
    func syncSettings() {
        audio.setVolumes(ambience: settings.ambienceVolume, effects: settings.effectsVolume)
        haptics.isEnabled = settings.hapticsEnabled
    }

    // MARK: - 파생 상태

    var currentScene: SceneDefinition? {
        data.scene(id: save.sceneId)
    }

    var canContinue: Bool { SaveManager.hasSave }

    var evidenceItems: [EvidenceItem] {
        save.inventory.compactMap { EvidenceItem.catalog[$0] }
    }

    func isHotspotUnlocked(_ hotspot: HotspotDefinition) -> Bool {
        hotspot.requiredFlag.map { save.flags.contains($0) } ?? true
    }

    func isPuzzleSolved(_ id: String) -> Bool {
        save.solvedPuzzles.contains(id)
    }

    var isExitUnlocked: Bool {
        guard let scene = currentScene else { return false }
        return save.flags.contains(scene.exit.requiredFlag)
    }

    // MARK: - 게임 시작·복원

    func startNewGame() {
        scriptTask?.cancel()
        SaveManager.deleteSave()
        save = SaveState()
        audio.start()
        phase = .cutscene(id: "prologue")
        runScript(cutsceneSteps("prologue")) { [weak self] in
            self?.enterFirstScene()
        }
    }

    func continueGame() {
        guard let loaded = SaveManager.loadSave(), let scene = data.scene(id: loaded.sceneId) else {
            startNewGame()
            return
        }
        scriptTask?.cancel()
        save = loaded
        audio.start()
        phase = .playing
        lightingPreset = scene.lightingPreset
        audio.applyAmbience(scene.ambiencePreset)
        if scene.ambiencePreset == .judgement, !save.solvedPuzzles.contains("verdict_scale") {
            audio.handle(.heartbeatStart, currentAmbience: .judgement)
            haptics.play(.heartbeatSlow)
        }
    }

    private func enterFirstScene() {
        guard let scene = data.scene(id: "scene1") else { return }
        save.prologueSeen = true
        phase = .playing
        markEnteredAndAutosave(scene)
        runScript(scene.entryScript)
    }

    /// 메뉴로 저장 후 이탈 (진행은 오토세이브로 보존)
    func quitToMenu() {
        scriptTask?.cancel()
        scriptTask = nil
        advanceContinuation?.resume()
        advanceContinuation = nil
        currentLine = nil
        isScriptRunning = false
        activePuzzle = nil
        endingCardVisible = false
        transitionActive = false
        haptics.stopAll()
        audio.hardSilence(fade: 0.4)
        if phase == .playing {
            SaveManager.write(save)
        }
        phase = .menu
    }

    /// 앱이 백그라운드로 갈 때 호출
    func autosaveNow() {
        guard phase == .playing else { return }
        SaveManager.write(save)
    }

    /// 플레이 시간 누적 (뷰의 타이머에서 호출)
    func accruePlaytime(_ seconds: Double) {
        guard phase == .playing else { return }
        save.playSeconds += seconds
    }

    // MARK: - 플레이어 인텐트

    /// 대사 진행 탭
    func advanceLine() {
        advanceContinuation?.resume()
        advanceContinuation = nil
    }

    func tapHotspot(_ hotspot: HotspotDefinition) {
        guard phase == .playing, !isScriptRunning, activePuzzle == nil else { return }
        guard let scene = currentScene else { return }

        if let flag = hotspot.requiredFlag, !save.flags.contains(flag) {
            audio.play(.tap)
            presentOneOff(hotspot.lockedPrompt ?? "지금은 살펴볼 수 없다.")
            return
        }

        if let puzzleId = hotspot.puzzleId {
            if save.solvedPuzzles.contains(puzzleId) {
                presentOneOff(hotspot.repeatText ?? "더 살펴볼 것은 없다.")
            } else if let puzzle = data.puzzles[puzzleId] {
                audio.play(.tap)
                activePuzzle = puzzle
            }
            return
        }

        let seenFlag = "seen_\(scene.id)_\(hotspot.id)"
        if save.flags.contains(seenFlag) {
            presentOneOff(hotspot.repeatText ?? "더 살펴볼 것은 없다.")
        } else if let script = hotspot.examineScript {
            save.flags.insert(seenFlag)
            audio.play(.tap)
            runScript(script)
        }
    }

    func tapExit() {
        guard phase == .playing, !isScriptRunning, activePuzzle == nil else { return }
        guard let scene = currentScene else { return }
        if save.flags.contains(scene.exit.requiredFlag) {
            runScript(scene.exitScript)
        } else {
            presentOneOff(scene.exit.lockedPrompt)
        }
    }

    // MARK: - 퍼즐 연동

    /// 퍼즐 뷰가 정답을 맞혔을 때 호출
    func puzzleSolved(_ puzzle: PuzzleDefinition, verdict: Verdict? = nil) {
        save.solvedPuzzles.insert(puzzle.id)
        if let verdict {
            save.verdict = verdict
        }
        activePuzzle = nil
        audio.play(.unlock)
        SaveManager.write(save)
        runScript(puzzle.successScript)
    }

    /// 퍼즐 뷰의 오답 피드백 (사운드·햅틱)
    func puzzleAttemptFailed() {
        audio.play(.wrong)
        haptics.play(.lowPulse)
    }

    func dismissPuzzle() {
        guard let puzzle = activePuzzle, puzzle.cancelable else { return }
        activePuzzle = nil
    }

    /// 코드 자물쇠의 선행 단서 플래그 확인
    func flagsPresent(_ flags: [String]?) -> Bool {
        guard let flags else { return true }
        return flags.allSatisfy { save.flags.contains($0) }
    }

    /// 저울 퍼즐: 증거 배치 수에 따라 심장박동 점증
    func verdictTensionChanged(placedCount: Int, total: Int) {
        let intensity = total > 0 ? Double(placedCount) / Double(total) : 0
        audio.setHeartbeatIntensity(intensity)
        haptics.setHeartbeatIntensity(intensity)
    }

    // MARK: - 힌트

    func revealedHints(for puzzleId: String) -> [String] {
        hintManager.revealedTiers(for: puzzleId, save: save)
    }

    func hintTierCount(for puzzleId: String) -> Int {
        hintManager.tierCount(for: puzzleId)
    }

    func revealNextHint(for puzzleId: String) -> String? {
        let hint = hintManager.revealNext(for: puzzleId, save: &save)
        if hint != nil { SaveManager.write(save) }
        return hint
    }

    // MARK: - 엔딩

    /// 엔딩 카드 닫기 (카드를 내려놓는다)
    func dismissEndingCard() {
        endingCardVisible = false
        advanceContinuation?.resume()
        advanceContinuation = nil
    }

    var currentEnding: EndingDefinition? {
        save.verdict.flatMap { data.ending(for: $0) }
    }

    /// 마지막 문장에서 탭 → 크레딧
    func finalLineTapped() {
        phase = .credits
    }

    /// 크레딧 종료 → 메뉴 (완주한 세이브는 삭제)
    func creditsFinished() {
        SaveManager.deleteSave()
        save = SaveState()
        phase = .menu
    }

    // MARK: - 스크립트 실행기

    private func cutsceneSteps(_ id: String) -> [ScriptStep] {
        data.cutscenes[id]?.steps ?? []
    }

    private func presentOneOff(_ text: String) {
        runScript([.monologue(text: text)])
    }

    private func runScript(_ steps: [ScriptStep], completion: (@MainActor () -> Void)? = nil) {
        guard !isScriptRunning else { return }
        isScriptRunning = true
        scriptTask = Task { [weak self] in
            await self?.execute(steps)
            guard let self, !Task.isCancelled else { return }
            self.isScriptRunning = false
            completion?()
        }
    }

    private func execute(_ steps: [ScriptStep]) async {
        for step in steps {
            if Task.isCancelled { return }
            switch step {
            case .monologue(let text):
                await present(ScriptLine(kind: .monologue, text: text))
            case .caption(let text):
                await present(ScriptLine(kind: .caption, text: text))
            case .voice(let speaker, let text):
                await present(ScriptLine(kind: .voice(speaker: speaker), text: text))
            case .lighting(let preset):
                withAnimation(.easeInOut(duration: 1.6)) {
                    lightingPreset = preset
                }
            case .sound(let event):
                audio.handle(event, currentAmbience: currentScene?.ambiencePreset ?? .silence)
                if event == .heartbeatStart {
                    haptics.play(.heartbeatSlow)
                }
                if event == .allStop {
                    haptics.stopAll()
                }
            case .haptic(let pattern):
                haptics.play(pattern)
            case .wait(let seconds):
                try? await Task.sleep(for: .seconds(seconds))
            case .silence:
                // 배경음악이 '뚝' 끊기는 연출 — Scene 1 이름 발견
                audio.hardSilence()
                haptics.stopAll()
            case .setFlag(let flag):
                save.flags.insert(flag)
            case .item(let id):
                if !save.inventory.contains(id) {
                    save.inventory.append(id)
                }
            case .achievement(let id):
                achievements.unlock(id)
            case .transition(let to, let style):
                await performTransition(to: to, style: style)
            case .endingCard:
                await presentEndingCard()
            case .ending:
                await performEnding()
            }
        }
    }

    /// 대사 한 줄을 표시하고 플레이어의 탭을 기다린다
    private func present(_ line: ScriptLine) async {
        currentLine = line
        UIAccessibility.post(notification: .announcement, argument: line.text)
        await withCheckedContinuation { continuation in
            advanceContinuation = continuation
        }
        currentLine = nil
        // 연속 대사의 호흡
        try? await Task.sleep(for: .milliseconds(120))
    }

    private func performTransition(to sceneId: String, style: TransitionStyle?) async {
        guard let next = data.scene(id: sceneId) else { return }
        transitionStyle = style ?? next.transitionStyle
        withAnimation(.easeInOut(duration: 0.9)) {
            transitionActive = true
        }
        try? await Task.sleep(for: .seconds(1.1))

        save.sceneId = sceneId
        lightingPreset = next.lightingPreset
        audio.applyAmbience(next.ambiencePreset)
        haptics.stopAll()
        markEnteredAndAutosave(next)

        try? await Task.sleep(for: .seconds(0.5))
        withAnimation(.easeInOut(duration: 1.2)) {
            transitionActive = false
        }
        try? await Task.sleep(for: .seconds(0.9))

        let enteredFlag = "entered_\(sceneId)"
        if !save.flags.contains(enteredFlag) {
            save.flags.insert(enteredFlag)
            await execute(next.entryScript)
        }
    }

    private func markEnteredAndAutosave(_ scene: SceneDefinition) {
        if scene.id == "scene1" {
            save.flags.insert("entered_scene1")
        }
        SaveManager.write(save)
    }

    private func presentEndingCard() async {
        endingCardVisible = true
        await withCheckedContinuation { continuation in
            advanceContinuation = continuation
        }
        SaveManager.write(save)
    }

    private func performEnding() async {
        guard let verdict = save.verdict else { return }
        achievements.recordEnding(verdict: verdict, hintsUsed: save.hintsUsed)
        audio.hardSilence(fade: 1.5)
        phase = .cutscene(id: "epilogue")
        await execute(cutsceneSteps("epilogue"))
        phase = .finalLine
    }
}

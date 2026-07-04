import SwiftUI

/// 인게임 컨테이너 — 씬 스테이지 위에 HUD·대사·퍼즐·전환·엔딩 카드를 겹친다.
struct GamePlayView: View {
    @Environment(GameEngine.self) private var engine
    @State private var parallax = MotionParallaxProvider()
    @State private var showEvidence = false
    @State private var showPauseMenu = false

    var body: some View {
        ZStack {
            Theme.background.ignoresSafeArea()

            if let scene = engine.currentScene {
                SceneStageView(scene: scene, parallaxTilt: parallax.tilt)
                    .id(scene.id)

                hud(scene: scene)
            }

            // 대사 자막 (전면을 덮어 탭으로 진행)
            if let line = engine.currentLine, engine.phase == .playing {
                DialogueOverlayView(line: line)
                    .transition(.opacity)
                    .zIndex(3)
            }

            // 퍼즐
            if let puzzle = engine.activePuzzle {
                Color.black.opacity(0.55)
                    .ignoresSafeArea()
                    .onTapGesture { engine.dismissPuzzle() }
                    .zIndex(4)
                PuzzleHostView(puzzle: puzzle)
                    .transition(.scale(scale: 0.96).combined(with: .opacity))
                    .zIndex(5)
            }

            // 엔딩 카드
            if engine.endingCardVisible {
                EndingCardView()
                    .transition(.opacity)
                    .zIndex(6)
            }

            // 공간 전환 오버레이
            TransitionOverlayView(
                style: engine.transitionStyle,
                active: engine.transitionActive,
                fogColor: engine.currentScene?.palette.fogColor ?? .black
            )
            .zIndex(8)

            // 업적 토스트
            AchievementToastHost()
                .zIndex(9)
        }
        .animation(.easeInOut(duration: 0.25), value: engine.activePuzzle?.id)
        .animation(.easeInOut(duration: 0.4), value: engine.endingCardVisible)
        .statusBarHidden()
        .persistentSystemOverlays(.hidden)
        .sheet(isPresented: $showEvidence) {
            EvidenceView()
                .presentationDetents([.medium])
                .presentationBackground(Theme.surface)
        }
        .confirmationDialog("잠시 멈춥니다", isPresented: $showPauseMenu, titleVisibility: .visible) {
            Button("계속하기") {}
            Button("저장하고 메뉴로", role: .destructive) {
                parallax.stop()
                engine.quitToMenu()
            }
        } message: {
            Text("진행은 자동으로 저장됩니다.")
        }
        .onAppear {
            if !engine.settings.effectiveReduceMotion {
                parallax.start()
            }
        }
        .onDisappear {
            parallax.stop()
        }
        .task {
            // 플레이 시간 누적
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(5))
                engine.accruePlaytime(5)
            }
        }
    }

    // MARK: - HUD

    private func hud(scene: SceneDefinition) -> some View {
        // 마지막 방(순백)에서는 어두운 잉크로 대비를 유지한다
        let isLight = scene.artKey == .lastRoom
        return VStack {
            HStack(alignment: .top) {
                // 씬 표기
                VStack(alignment: .leading, spacing: 2) {
                    Text("Scene \(scene.index)")
                        .font(Theme.font(11, .medium))
                        .foregroundStyle(isLight ? Theme.paperInk.opacity(0.6) : Theme.inkDim)
                    Text(scene.title)
                        .font(Theme.sceneTitle)
                        .foregroundStyle(isLight ? Theme.paperInk : Theme.ink.opacity(0.9))
                }
                .accessibilityElement(children: .combine)

                Spacer()

                HStack(spacing: 10) {
                    if !engine.save.inventory.isEmpty {
                        hudButton(symbol: "doc.on.doc", label: "증거 \(engine.save.inventory.count)점") {
                            showEvidence = true
                        }
                    }
                    hudButton(symbol: "pause", label: "일시 정지") {
                        showPauseMenu = true
                    }
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 16)

            Spacer()
        }
    }

    private func hudButton(symbol: String, label: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: 15, weight: .medium))
                .foregroundStyle(Theme.ink.opacity(0.85))
                .frame(width: 40, height: 40)
                .background(Circle().fill(.black.opacity(0.35)))
                .overlay(Circle().strokeBorder(Color.white.opacity(0.10), lineWidth: 1))
        }
        .buttonStyle(PressableButtonStyle())
        .accessibilityLabel(label)
    }
}

/// 업적 해금 토스트 표시기
struct AchievementToastHost: View {
    @Environment(GameEngine.self) private var engine
    @State private var current: AchievementDefinition?
    @State private var isProcessing = false

    var body: some View {
        VStack {
            if let current {
                HStack(spacing: 12) {
                    Image(systemName: "seal")
                        .font(.system(size: 18))
                        .foregroundStyle(Theme.gold)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("업적 해금")
                            .font(Theme.font(11, .medium))
                            .foregroundStyle(Theme.inkDim)
                        Text(current.title)
                            .font(Theme.bodyMedium)
                            .foregroundStyle(Theme.ink)
                    }
                }
                .padding(.horizontal, 18)
                .padding(.vertical, 12)
                .background(
                    Capsule().fill(Theme.surface.opacity(0.95))
                        .overlay(Capsule().strokeBorder(Theme.gold.opacity(0.3), lineWidth: 1))
                )
                .transition(.move(edge: .top).combined(with: .opacity))
                .accessibilityLabel("업적 해금: \(current.title)")
            }
            Spacer()
        }
        .padding(.top, 60)
        .animation(.spring(duration: 0.5), value: current?.id)
        .allowsHitTesting(false)
        .onChange(of: engine.achievements.pendingToasts.count) {
            processQueue()
        }
        .onAppear {
            processQueue()
        }
    }

    /// 큐를 순차 소비한다. 뷰 수명과 무관한 단일 처리 루프라 취소·중복에 안전하다.
    private func processQueue() {
        guard !isProcessing, !engine.achievements.pendingToasts.isEmpty else { return }
        isProcessing = true
        Task { @MainActor in
            while let toast = engine.achievements.consumeToast() {
                current = toast
                try? await Task.sleep(for: .seconds(2.8))
                current = nil
                try? await Task.sleep(for: .milliseconds(350))
            }
            isProcessing = false
        }
    }
}

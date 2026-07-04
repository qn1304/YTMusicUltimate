import SwiftUI

/// 메인 메뉴 — 정갈한 추모 공간의 톤으로 게임의 첫인상을 만든다.
struct MainMenuView: View {
    @Environment(GameEngine.self) private var engine
    @State private var viewModel = MenuViewModel()
    @State private var titleVisible = false

    var body: some View {
        ZStack {
            // 배경 — 추모관의 어둠과 금빛
            Theme.background.ignoresSafeArea()
            RadialGradient(
                colors: [Theme.gold.opacity(0.08), Color.clear],
                center: UnitPoint(x: 0.5, y: 0.28),
                startRadius: 20, endRadius: 420
            )
            .ignoresSafeArea()

            if !engine.settings.effectiveReduceMotion {
                AtmosphereView(
                    artKey: .memorial,
                    palette: ScenePalette(
                        background: "#1C1916", midground: "#2B2620",
                        accent: "#C9A468", fog: "#3A342B"
                    ),
                    reduceMotion: false
                )
                .ignoresSafeArea()
                .opacity(0.7)
            }

            VStack(spacing: 0) {
                Spacer()

                // 타이틀
                VStack(spacing: 12) {
                    Text("사라진 증인")
                        .font(Theme.font(40, .bold, relativeTo: .largeTitle))
                        .foregroundStyle(Theme.ink)
                        .kerning(6)
                    Text("당신은, 그날 밤을 다시 살아야 한다")
                        .font(Theme.font(14, .medium))
                        .foregroundStyle(Theme.inkDim)
                        .kerning(1)
                }
                .opacity(titleVisible ? 1 : 0)
                .offset(y: titleVisible ? 0 : 8)
                .accessibilityElement(children: .combine)

                Spacer()

                // 메뉴 버튼
                VStack(spacing: 12) {
                    if let summary = viewModel.saveSummary {
                        PrimaryButton(
                            title: "이어하기",
                            subtitle: "\(summary.sceneTitle) · \(summary.playtime)",
                            prominent: true
                        ) {
                            engine.continueGame()
                        }
                    }

                    PrimaryButton(
                        title: "새 게임",
                        prominent: viewModel.saveSummary == nil
                    ) {
                        viewModel.requestNewGame(engine: engine)
                    }

                    HStack(spacing: 12) {
                        menuChip("업적", symbol: "seal") {
                            viewModel.showAchievements = true
                        }
                        menuChip("설정", symbol: "gearshape") {
                            viewModel.showSettings = true
                        }
                        menuChip("크레딧", symbol: "text.alignleft") {
                            viewModel.showCredits = true
                        }
                    }
                }
                .frame(maxWidth: 380)
                .padding(.horizontal, 32)
                .padding(.bottom, 60)
                .opacity(titleVisible ? 1 : 0)
            }
        }
        .statusBarHidden()
        .onAppear {
            viewModel.refresh(data: engine.data)
            withAnimation(.easeOut(duration: 1.6).delay(0.2)) {
                titleVisible = true
            }
        }
        .confirmationDialog(
            "저장된 진행이 있습니다",
            isPresented: $viewModel.showOverwriteConfirm,
            titleVisibility: .visible
        ) {
            Button("새로 시작 (기존 진행 삭제)", role: .destructive) {
                engine.startNewGame()
            }
            Button("취소", role: .cancel) {}
        } message: {
            Text("새 게임을 시작하면 저장된 진행이 삭제됩니다.")
        }
        .sheet(isPresented: $viewModel.showSettings) {
            SettingsView()
        }
        .sheet(isPresented: $viewModel.showAchievements) {
            AchievementsView()
        }
        .fullScreenCover(isPresented: $viewModel.showCredits) {
            CreditsView(fromEnding: false) {
                viewModel.showCredits = false
            }
        }
    }

    private func menuChip(_ title: String, symbol: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 6) {
                Image(systemName: symbol)
                    .font(.system(size: 17, weight: .light))
                Text(title)
                    .font(Theme.font(12, .medium))
            }
            .foregroundStyle(Theme.inkDim)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 12)
            .background(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(Theme.surface)
            )
        }
        .buttonStyle(PressableButtonStyle())
        .accessibilityLabel(title)
    }
}

import SwiftUI

/// 설정 화면 — 음량·진동·자막 크기·모션 감소·타자 효과·진행 초기화
struct SettingsView: View {
    @Environment(GameEngine.self) private var engine
    @Environment(\.dismiss) private var dismiss
    @State private var showResetConfirm = false

    var body: some View {
        @Bindable var settings = engine.settings

        NavigationStack {
            List {
                Section("소리") {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("배경 음향")
                            .font(Theme.caption)
                            .foregroundStyle(Theme.inkDim)
                        Slider(value: $settings.ambienceVolume, in: 0...1)
                            .tint(Theme.gold)
                            .accessibilityLabel("배경 음향 음량")
                    }
                    VStack(alignment: .leading, spacing: 6) {
                        Text("효과음")
                            .font(Theme.caption)
                            .foregroundStyle(Theme.inkDim)
                        Slider(value: $settings.effectsVolume, in: 0...1)
                            .tint(Theme.gold)
                            .accessibilityLabel("효과음 음량")
                    }
                }
                .listRowBackground(Theme.surfaceRaised)

                Section("촉각") {
                    Toggle("진동(햅틱)", isOn: $settings.hapticsEnabled)
                        .tint(Theme.gold)
                }
                .listRowBackground(Theme.surfaceRaised)

                Section("표시") {
                    Picker("자막 크기", selection: $settings.subtitleScale) {
                        ForEach(SubtitleScale.allCases) { scale in
                            Text(scale.label).tag(scale)
                        }
                    }
                    Toggle("대사 타자 효과", isOn: $settings.typewriterEnabled)
                        .tint(Theme.gold)
                    Toggle("모션 줄이기", isOn: $settings.reduceMotion)
                        .tint(Theme.gold)
                }
                .listRowBackground(Theme.surfaceRaised)

                Section {
                    Button(role: .destructive) {
                        showResetConfirm = true
                    } label: {
                        Text("진행 상황 초기화")
                    }
                    .disabled(!engine.canContinue)
                } footer: {
                    Text("저장된 게임 진행이 삭제됩니다. 업적과 경험한 엔딩 기록은 유지됩니다.")
                        .font(Theme.font(11, .regular))
                }
                .listRowBackground(Theme.surfaceRaised)
            }
            .scrollContentBackground(.hidden)
            .background(Theme.background)
            .font(Theme.body)
            .foregroundStyle(Theme.ink)
            .navigationTitle("설정")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("완료") { dismiss() }
                        .foregroundStyle(Theme.gold)
                }
            }
            .confirmationDialog(
                "정말 초기화할까요?",
                isPresented: $showResetConfirm,
                titleVisibility: .visible
            ) {
                Button("진행 삭제", role: .destructive) {
                    SaveManager.deleteSave()
                }
                Button("취소", role: .cancel) {}
            } message: {
                Text("이 동작은 되돌릴 수 없습니다.")
            }
            .onChange(of: settings.ambienceVolume) { engine.syncSettings() }
            .onChange(of: settings.effectsVolume) { engine.syncSettings() }
            .onChange(of: settings.hapticsEnabled) { engine.syncSettings() }
        }
        .preferredColorScheme(.dark)
    }
}

import SwiftUI

/// 업적 화면. 숨김 업적은 해금 전까지 내용을 가려 스포일러를 방지한다.
struct AchievementsView: View {
    @Environment(GameEngine.self) private var engine
    @Environment(\.dismiss) private var dismiss

    private var unlockedCount: Int {
        engine.achievements.all.filter { engine.achievements.isUnlocked($0.id) }.count
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 12) {
                    Text("\(unlockedCount) / \(engine.achievements.all.count) 해금")
                        .font(Theme.caption)
                        .foregroundStyle(Theme.inkDim)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.bottom, 4)

                    ForEach(engine.achievements.all) { achievement in
                        row(achievement)
                    }
                }
                .padding(20)
            }
            .background(Theme.background)
            .navigationTitle("업적")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("완료") { dismiss() }
                        .foregroundStyle(Theme.gold)
                }
            }
        }
        .preferredColorScheme(.dark)
    }

    private func row(_ achievement: AchievementDefinition) -> some View {
        let unlocked = engine.achievements.isUnlocked(achievement.id)
        let masked = achievement.hidden && !unlocked

        return HStack(spacing: 14) {
            Image(systemName: unlocked ? "seal.fill" : "seal")
                .font(.system(size: 22, weight: .light))
                .foregroundStyle(unlocked ? Theme.gold : Theme.inkDim.opacity(0.5))
                .frame(width: 32)

            VStack(alignment: .leading, spacing: 4) {
                Text(masked ? "숨겨진 업적" : achievement.title)
                    .font(Theme.bodyMedium)
                    .foregroundStyle(unlocked ? Theme.ink : Theme.inkDim)
                Text(masked ? "그날 밤을 끝까지 살아내면 드러납니다." : achievement.detail)
                    .font(Theme.caption)
                    .foregroundStyle(Theme.inkDim.opacity(0.85))
                    .fixedSize(horizontal: false, vertical: true)
                if unlocked, let date = engine.achievements.unlockedDate(achievement.id) {
                    Text(PlaytimeFormatter.savedAt(date))
                        .font(Theme.font(11, .regular))
                        .foregroundStyle(Theme.inkDim.opacity(0.6))
                }
            }
            Spacer()
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(Theme.surfaceRaised.opacity(unlocked ? 1 : 0.6))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .strokeBorder(unlocked ? Theme.gold.opacity(0.25) : Color.clear, lineWidth: 1)
        )
        .accessibilityElement(children: .combine)
        .accessibilityLabel(
            masked
                ? "숨겨진 업적, 미해금"
                : "\(achievement.title), \(unlocked ? "해금됨" : "미해금"), \(achievement.detail)"
        )
    }
}

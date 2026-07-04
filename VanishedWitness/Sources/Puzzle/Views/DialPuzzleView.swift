import SwiftUI

/// 문장 다이얼 자물쇠 — Scene 4.
/// 편지의 마지막 문장을 링별 단어로 조합한다. 「이제 · 네가 · 결정 · 해」
struct DialPuzzleView: View {
    @Environment(GameEngine.self) private var engine
    let puzzle: PuzzleDefinition
    let config: DialConfig

    @State private var selection: [Int]
    @State private var feedback: String?
    @State private var isError = false

    init(puzzle: PuzzleDefinition, config: DialConfig) {
        self.puzzle = puzzle
        self.config = config
        _selection = State(initialValue: Array(repeating: 0, count: config.rings.count))
    }

    var body: some View {
        VStack(spacing: 20) {
            // 조합 중인 문장 미리보기
            Text(sentencePreview)
                .font(Theme.font(19, .semiBold))
                .foregroundStyle(isError ? Theme.judgement : Theme.gold)
                .modifier(ShakeEffect(shakes: isError ? 2 : 0))
                .accessibilityLabel("현재 조합: \(sentencePreview)")

            VStack(spacing: 12) {
                ForEach(0..<config.rings.count, id: \.self) { ring in
                    ringView(ring)
                }
            }

            if let feedback {
                Text(feedback)
                    .font(Theme.caption)
                    .foregroundStyle(Theme.judgement.opacity(0.9))
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }

            PrimaryButton(title: "다이얼을 맞춘다", prominent: true) {
                check()
            }
        }
        .animation(.easeInOut(duration: 0.2), value: feedback)
    }

    private var sentencePreview: String {
        (0..<config.rings.count)
            .map { config.rings[$0].options[selection[$0]] }
            .joined(separator: " · ")
    }

    private func ringView(_ ring: Int) -> some View {
        HStack(spacing: 14) {
            Button {
                rotate(ring, by: -1)
            } label: {
                Image(systemName: "chevron.left")
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(Theme.gold)
                    .frame(width: 44, height: 44)
                    .background(Circle().fill(Theme.surfaceRaised))
            }
            .buttonStyle(PressableButtonStyle())
            .accessibilityLabel("\(ring + 1)번 링 왼쪽으로 돌리기")

            Text(config.rings[ring].options[selection[ring]])
                .font(Theme.font(18, .medium))
                .foregroundStyle(Theme.ink)
                .frame(maxWidth: .infinity, minHeight: 48)
                .background(
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .fill(Theme.background)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .strokeBorder(Theme.gold.opacity(0.3), lineWidth: 1)
                )
                .contentTransition(.numericText())
                .accessibilityLabel("\(ring + 1)번 링: \(config.rings[ring].options[selection[ring]])")

            Button {
                rotate(ring, by: 1)
            } label: {
                Image(systemName: "chevron.right")
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(Theme.gold)
                    .frame(width: 44, height: 44)
                    .background(Circle().fill(Theme.surfaceRaised))
            }
            .buttonStyle(PressableButtonStyle())
            .accessibilityLabel("\(ring + 1)번 링 오른쪽으로 돌리기")
        }
    }

    private func rotate(_ ring: Int, by delta: Int) {
        let count = config.rings[ring].options.count
        withAnimation(.easeOut(duration: 0.18)) {
            selection[ring] = ((selection[ring] + delta) % count + count) % count
        }
        feedback = nil
        isError = false
        engine.audio.play(.tap)
        engine.haptics.play(.lowPulse)
    }

    private func check() {
        if selection == config.answer {
            engine.puzzleSolved(puzzle)
        } else {
            withAnimation(.linear(duration: 0.35)) {
                isError = true
            }
            feedback = config.wrongText
            engine.puzzleAttemptFailed()
        }
    }
}

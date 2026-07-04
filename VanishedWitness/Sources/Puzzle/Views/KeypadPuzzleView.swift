import SwiftUI

/// 단서 조합 암호 — Scene 3 서류 캐비닛.
/// 무시된 진술이 기록된 시각(11시 23분)을 스스로 조합해 입력한다.
struct KeypadPuzzleView: View {
    @Environment(GameEngine.self) private var engine
    let puzzle: PuzzleDefinition
    let config: KeypadConfig

    @State private var entered = ""
    @State private var isError = false
    @State private var feedback: String?

    var body: some View {
        VStack(spacing: 20) {
            CodeSlotsView(length: config.maxLength, entered: entered, isError: isError)
                .modifier(ShakeEffect(shakes: isError ? 2 : 0))

            if let feedback {
                Text(feedback)
                    .font(Theme.caption)
                    .foregroundStyle(Theme.judgement.opacity(0.9))
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }

            NumberPadView(
                onDigit: { digit in
                    guard entered.count < config.maxLength else { return }
                    isError = false
                    feedback = nil
                    entered.append(digit)
                    engine.audio.play(.tap)
                    if entered.count == config.maxLength {
                        check()
                    }
                },
                onDelete: {
                    guard !entered.isEmpty else { return }
                    isError = false
                    feedback = nil
                    entered.removeLast()
                }
            )
        }
        .animation(.easeInOut(duration: 0.2), value: feedback)
    }

    private func check() {
        if entered == config.answer {
            engine.puzzleSolved(puzzle)
        } else {
            withAnimation(.linear(duration: 0.35)) {
                isError = true
            }
            feedback = config.wrongText
            engine.puzzleAttemptFailed()
            Task { @MainActor in
                try? await Task.sleep(for: .milliseconds(650))
                entered = ""
                isError = false
            }
        }
    }
}

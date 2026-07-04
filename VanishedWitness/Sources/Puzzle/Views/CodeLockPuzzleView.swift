import SwiftUI

/// 숫자 코드 자물쇠 — Scene 2 거실 캐비닛.
/// 선행 단서(뉴스 날짜·일기장)를 보기 전에는 입력 자체를 막아,
/// '무작정 찍기'가 아니라 추리의 결론으로 열리게 한다.
struct CodeLockPuzzleView: View {
    @Environment(GameEngine.self) private var engine
    let puzzle: PuzzleDefinition
    let config: CodeLockConfig

    @State private var entered = ""
    @State private var isError = false
    @State private var feedback: String?

    private var cluesReady: Bool {
        engine.flagsPresent(config.requiredFlags)
    }

    var body: some View {
        VStack(spacing: 20) {
            if cluesReady {
                Text(config.keypadHint)
                    .font(Theme.caption)
                    .foregroundStyle(Theme.inkDim)

                CodeSlotsView(length: config.length, entered: entered, isError: isError)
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
                        guard entered.count < config.length else { return }
                        isError = false
                        feedback = nil
                        entered.append(digit)
                        engine.audio.play(.tap)
                        if entered.count == config.length {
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
            } else {
                VStack(spacing: 12) {
                    Image(systemName: "lock.fill")
                        .font(.system(size: 34))
                        .foregroundStyle(Theme.inkDim)
                    Text(config.missingFlagText ?? "아직 단서가 부족하다.")
                        .font(Theme.body)
                        .foregroundStyle(Theme.inkDim)
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(.vertical, 30)
            }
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

/// 오답 셰이크 효과
struct ShakeEffect: GeometryEffect {
    var shakes: CGFloat
    var animatableData: CGFloat {
        get { shakes }
        set { shakes = newValue }
    }

    func effectValue(size: CGSize) -> ProjectionTransform {
        ProjectionTransform(CGAffineTransform(translationX: sin(shakes * .pi * 4) * 7, y: 0))
    }
}

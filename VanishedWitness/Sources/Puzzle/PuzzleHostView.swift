import SwiftUI

/// 퍼즐 공통 호스트.
/// 퍼즐 정의(JSON)의 engine 종류에 따라 알맞은 엔진 뷰를 띄우고,
/// 제목·지시문·힌트·닫기 등 공통 크롬을 담당한다.
struct PuzzleHostView: View {
    @Environment(GameEngine.self) private var engine
    let puzzle: PuzzleDefinition

    @State private var showHints = false

    var body: some View {
        VStack(spacing: 0) {
            header
            Divider().overlay(Theme.gold.opacity(0.2))

            ScrollView {
                engineView
                    .padding(20)
            }
            .scrollBounceBehavior(.basedOnSize)
        }
        .frame(maxWidth: 560)
        .background(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .fill(Theme.surface)
                .shadow(color: .black.opacity(0.55), radius: 30, y: 12)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .strokeBorder(Theme.gold.opacity(0.18), lineWidth: 1)
        )
        .padding(20)
        .sheet(isPresented: $showHints) {
            HintPanelView(puzzleId: puzzle.id)
                .presentationDetents([.medium])
                .presentationBackground(Theme.surface)
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel("\(puzzle.title) 퍼즐")
    }

    private var header: some View {
        HStack(alignment: .top, spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text(puzzle.title)
                    .font(Theme.sceneTitle)
                    .foregroundStyle(Theme.ink)
                Text(puzzle.prompt)
                    .font(Theme.caption)
                    .foregroundStyle(Theme.inkDim)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer()

            if engine.hintTierCount(for: puzzle.id) > 0 {
                Button {
                    showHints = true
                } label: {
                    Image(systemName: "questionmark.circle")
                        .font(.system(size: 20))
                        .foregroundStyle(Theme.inkDim)
                        .padding(8)
                }
                .buttonStyle(PressableButtonStyle())
                .accessibilityLabel("힌트 보기")
            }

            if puzzle.cancelable {
                Button {
                    engine.dismissPuzzle()
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 22))
                        .foregroundStyle(Theme.inkDim)
                        .padding(8)
                }
                .buttonStyle(PressableButtonStyle())
                .accessibilityLabel("퍼즐 닫기")
            }
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 16)
    }

    @ViewBuilder
    private var engineView: some View {
        switch puzzle.engine {
        case .search:
            if let config = puzzle.search {
                SearchPuzzleView(puzzle: puzzle, config: config)
            }
        case .codeLock:
            if let config = puzzle.codeLock {
                CodeLockPuzzleView(puzzle: puzzle, config: config)
            }
        case .matching:
            if let config = puzzle.matching {
                MatchingPuzzleView(puzzle: puzzle, config: config)
            }
        case .keypad:
            if let config = puzzle.keypad {
                KeypadPuzzleView(puzzle: puzzle, config: config)
            }
        case .dial:
            if let config = puzzle.dial {
                DialPuzzleView(puzzle: puzzle, config: config)
            }
        case .verdict:
            if let config = puzzle.verdict {
                VerdictScaleView(puzzle: puzzle, config: config)
            }
        }
    }
}

/// 3단계 힌트 패널
struct HintPanelView: View {
    @Environment(GameEngine.self) private var engine
    @Environment(\.dismiss) private var dismiss
    let puzzleId: String

    @State private var revealed: [String] = []

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Text("힌트")
                    .font(Theme.sceneTitle)
                    .foregroundStyle(Theme.ink)
                Spacer()
                Button("닫기") { dismiss() }
                    .font(Theme.bodyMedium)
                    .foregroundStyle(Theme.gold)
            }

            if revealed.isEmpty {
                Text("힌트는 단계적으로 열립니다. 마지막 단계는 정답에 가깝습니다.")
                    .font(Theme.caption)
                    .foregroundStyle(Theme.inkDim)
            }

            ForEach(Array(revealed.enumerated()), id: \.offset) { index, hint in
                HStack(alignment: .top, spacing: 10) {
                    Text("\(index + 1)")
                        .font(Theme.caption)
                        .foregroundStyle(Theme.background)
                        .frame(width: 22, height: 22)
                        .background(Circle().fill(Theme.gold))
                    Text(hint)
                        .font(Theme.body)
                        .foregroundStyle(Theme.ink)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }

            let total = engine.hintTierCount(for: puzzleId)
            if revealed.count < total {
                PrimaryButton(title: "다음 힌트 보기 (\(revealed.count + 1)/\(total))") {
                    if let hint = engine.revealNextHint(for: puzzleId) {
                        withAnimation(.easeOut(duration: 0.25)) {
                            revealed.append(hint)
                        }
                    }
                }
            } else {
                Text("모든 힌트를 확인했습니다.")
                    .font(Theme.caption)
                    .foregroundStyle(Theme.inkDim)
                    .frame(maxWidth: .infinity)
            }

            Spacer(minLength: 0)
        }
        .padding(24)
        .onAppear {
            revealed = engine.revealedHints(for: puzzleId)
        }
    }
}

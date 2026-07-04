import SwiftUI

/// 탐색 퍼즐 — Scene 1 방명록.
/// 페이지를 넘기며 조문 기록을 읽다가, 눈을 피하고 싶은 이름을 직접 선택해야 한다.
struct SearchPuzzleView: View {
    @Environment(GameEngine.self) private var engine
    let puzzle: PuzzleDefinition
    let config: SearchConfig

    @State private var pageIndex = 0
    @State private var feedback: String?

    var body: some View {
        VStack(spacing: 16) {
            // 방명록 종이
            VStack(spacing: 0) {
                Text(config.pages[pageIndex].label)
                    .font(Theme.caption)
                    .foregroundStyle(Theme.paperInk.opacity(0.55))
                    .padding(.top, 18)

                VStack(spacing: 0) {
                    ForEach(config.pages[pageIndex].entries) { entry in
                        Button {
                            pick(entry)
                        } label: {
                            VStack(alignment: .leading, spacing: 4) {
                                Text(entry.name)
                                    .font(Theme.font(17, .semiBold))
                                    .foregroundStyle(Theme.paperInk)
                                Text(entry.message)
                                    .font(Theme.font(15, .regular))
                                    .foregroundStyle(Theme.paperInk.opacity(0.75))
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(.vertical, 14)
                            .padding(.horizontal, 20)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(PressableButtonStyle())
                        .accessibilityLabel("\(entry.name), \(entry.message)")
                        .accessibilityHint("이 기록을 선택합니다.")

                        if entry.id != config.pages[pageIndex].entries.last?.id {
                            Divider().overlay(Theme.paperInk.opacity(0.12))
                                .padding(.horizontal, 20)
                        }
                    }
                }
                .padding(.vertical, 8)
            }
            .frame(maxWidth: .infinity)
            .background(
                RoundedRectangle(cornerRadius: 6, style: .continuous)
                    .fill(Theme.paper)
                    .shadow(color: .black.opacity(0.3), radius: 8, y: 4)
            )

            if let feedback {
                Text(feedback)
                    .font(Theme.caption)
                    .foregroundStyle(Theme.inkDim)
                    .transition(.opacity)
            }

            // 페이지 넘김
            HStack {
                Button {
                    turnPage(-1)
                } label: {
                    Label("이전 장", systemImage: "chevron.left")
                        .font(Theme.bodyMedium)
                        .foregroundStyle(pageIndex > 0 ? Theme.gold : Theme.inkDim.opacity(0.4))
                }
                .disabled(pageIndex == 0)
                .buttonStyle(PressableButtonStyle())

                Spacer()
                Text("\(pageIndex + 1) / \(config.pages.count)")
                    .font(Theme.caption)
                    .foregroundStyle(Theme.inkDim)
                Spacer()

                Button {
                    turnPage(1)
                } label: {
                    Label("다음 장", systemImage: "chevron.right")
                        .font(Theme.bodyMedium)
                        .labelStyle(.trailingIcon)
                        .foregroundStyle(pageIndex < config.pages.count - 1 ? Theme.gold : Theme.inkDim.opacity(0.4))
                }
                .disabled(pageIndex == config.pages.count - 1)
                .buttonStyle(PressableButtonStyle())
            }
            .padding(.horizontal, 4)
        }
        .animation(.easeInOut(duration: 0.2), value: pageIndex)
        .animation(.easeInOut(duration: 0.2), value: feedback)
    }

    private func turnPage(_ delta: Int) {
        let next = pageIndex + delta
        guard config.pages.indices.contains(next) else { return }
        pageIndex = next
        feedback = nil
        engine.audio.play(.pageTurn)
    }

    private func pick(_ entry: SearchConfig.Entry) {
        if entry.id == config.targetEntryId {
            engine.puzzleSolved(puzzle)
        } else {
            feedback = config.wrongPickText
            engine.puzzleAttemptFailed()
        }
    }
}

/// 아이콘이 뒤에 오는 라벨 스타일 (다음 장 버튼)
struct TrailingIconLabelStyle: LabelStyle {
    func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: 4) {
            configuration.title
            configuration.icon
        }
    }
}

extension LabelStyle where Self == TrailingIconLabelStyle {
    static var trailingIcon: TrailingIconLabelStyle { TrailingIconLabelStyle() }
}

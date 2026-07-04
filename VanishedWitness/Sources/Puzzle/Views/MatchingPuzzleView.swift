import SwiftUI

/// 진술 대조 퍼즐 — Scene 3.
/// 한지수의 진술과 목격자 진술 중 서로 모순되는 쌍을 연결한다.
/// 왼쪽 하나 → 오른쪽 하나를 차례로 선택하면 연결이 생기고, 전부 연결한 뒤 대조한다.
struct MatchingPuzzleView: View {
    @Environment(GameEngine.self) private var engine
    let puzzle: PuzzleDefinition
    let config: MatchingConfig

    /// leftId → rightId
    @State private var links: [String: String] = [:]
    @State private var selectedLeft: String?
    @State private var feedback: String?

    private var linkColors: [Color] {
        [Theme.gold, Color(hex: "#7FA8B8"), Color(hex: "#A87F98")]
    }

    var body: some View {
        VStack(spacing: 18) {
            columnsView

            if let feedback {
                Text(feedback)
                    .font(Theme.caption)
                    .foregroundStyle(Theme.judgement.opacity(0.9))
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }

            PrimaryButton(title: "대조하기", prominent: links.count == config.pairs.count) {
                check()
            }
            .disabled(links.count < config.pairs.count)
            .opacity(links.count < config.pairs.count ? 0.5 : 1)
        }
        .animation(.easeInOut(duration: 0.2), value: links)
        .animation(.easeInOut(duration: 0.2), value: feedback)
    }

    private var columnsView: some View {
        VStack(spacing: 14) {
            HStack {
                Text(config.leftTitle)
                    .font(Theme.heading)
                    .foregroundStyle(Theme.ink)
                    .frame(maxWidth: .infinity)
                Text(config.rightTitle)
                    .font(Theme.heading)
                    .foregroundStyle(Theme.ink)
                    .frame(maxWidth: .infinity)
            }

            HStack(alignment: .top, spacing: 12) {
                VStack(spacing: 10) {
                    ForEach(config.left) { item in
                        statementCard(
                            item,
                            isSelected: selectedLeft == item.id,
                            linkColor: colorForLeft(item.id)
                        ) {
                            tapLeft(item.id)
                        }
                    }
                }
                VStack(spacing: 10) {
                    ForEach(config.right) { item in
                        statementCard(
                            item,
                            isSelected: false,
                            linkColor: colorForRight(item.id)
                        ) {
                            tapRight(item.id)
                        }
                    }
                }
            }
        }
    }

    private func statementCard(
        _ item: MatchingConfig.Item,
        isSelected: Bool,
        linkColor: Color?,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            Text(item.text)
                .font(Theme.font(13.5, .regular))
                .foregroundStyle(Theme.ink)
                .multilineTextAlignment(.leading)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(12)
                .background(
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .fill(Theme.surfaceRaised)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .strokeBorder(
                            isSelected ? Theme.gold : (linkColor ?? Theme.ink.opacity(0.08)),
                            lineWidth: isSelected || linkColor != nil ? 2 : 1
                        )
                )
        }
        .buttonStyle(PressableButtonStyle())
        .accessibilityLabel(item.text)
        .accessibilityHint(isSelected ? "선택됨" : "연결할 진술로 선택합니다.")
    }

    private func colorForLeft(_ id: String) -> Color? {
        guard let index = links.keys.sorted().firstIndex(of: id), links[id] != nil else { return nil }
        return linkColors[index % linkColors.count]
    }

    private func colorForRight(_ id: String) -> Color? {
        guard let left = links.first(where: { $0.value == id })?.key else { return nil }
        return colorForLeft(left)
    }

    private func tapLeft(_ id: String) {
        feedback = nil
        engine.audio.play(.tap)
        if links[id] != nil {
            links[id] = nil
            selectedLeft = nil
        } else {
            selectedLeft = (selectedLeft == id) ? nil : id
        }
    }

    private func tapRight(_ id: String) {
        feedback = nil
        guard let left = selectedLeft else {
            // 이미 연결된 오른쪽을 탭하면 해제
            if let existing = links.first(where: { $0.value == id })?.key {
                links[existing] = nil
            }
            return
        }
        // 이 오른쪽을 쓰고 있던 기존 연결은 해제
        if let existing = links.first(where: { $0.value == id })?.key {
            links[existing] = nil
        }
        links[left] = id
        selectedLeft = nil
        engine.audio.play(.tap)
    }

    private func check() {
        let correct = config.pairs.allSatisfy { pair in
            pair.count == 2 && links[pair[0]] == pair[1]
        }
        if correct {
            engine.puzzleSolved(puzzle)
        } else {
            feedback = config.wrongText
            engine.puzzleAttemptFailed()
        }
    }
}

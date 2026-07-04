import SwiftUI

/// 대사 오버레이 — 독백·소원의 음성을 하단 자막으로 표시한다.
/// 탭 한 번: 타자 효과 즉시 완료 / 두 번째 탭: 다음 대사로.
/// 페이싱을 전적으로 플레이어에게 맡기는 것이 이 게임의 호흡이다.
struct DialogueOverlayView: View {
    @Environment(GameEngine.self) private var engine
    let line: ScriptLine

    @State private var visibleCount = 0
    @State private var typingTask: Task<Void, Never>?

    private var isVoice: Bool {
        if case .voice = line.kind { return true }
        return false
    }

    private var speakerName: String? {
        if case .voice(let speaker) = line.kind { return speaker }
        return nil
    }

    private var typingDone: Bool {
        visibleCount >= line.text.count
    }

    var body: some View {
        VStack {
            Spacer()
            subtitleBox
                .padding(.horizontal, 20)
                .padding(.bottom, 34)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .contentShape(Rectangle())
        .onTapGesture {
            if typingDone {
                engine.advanceLine()
            } else {
                typingTask?.cancel()
                visibleCount = line.text.count
            }
        }
        .onAppear { startTyping() }
        .onChange(of: line) { startTyping() }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(a11yText)
        .accessibilityHint("탭하면 다음으로 진행합니다.")
        .accessibilityAddTraits(.isButton)
    }

    private var a11yText: String {
        speakerName.map { "\($0)의 목소리: \(line.text)" } ?? line.text
    }

    private var subtitleBox: some View {
        VStack(alignment: .leading, spacing: 8) {
            if let speakerName {
                Label {
                    Text(speakerName)
                        .font(Theme.font(13, .semiBold))
                } icon: {
                    Image(systemName: "speaker.wave.2")
                        .font(.system(size: 11))
                }
                .foregroundStyle(Theme.gold)
            }

            Text(visibleText)
                .font(Theme.subtitleFont(scale: engine.settings.subtitleScale))
                .foregroundStyle(Theme.ink)
                .lineSpacing(6)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
                .monospacedDigit()

            HStack {
                Spacer()
                Image(systemName: "hand.tap")
                    .font(.system(size: 11))
                    .foregroundStyle(Theme.inkDim.opacity(typingDone ? 0.8 : 0.0))
            }
        }
        .padding(18)
        .frame(maxWidth: 640)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(.black.opacity(isVoice ? 0.78 : 0.66))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .strokeBorder(
                    isVoice ? Theme.gold.opacity(0.35) : Color.white.opacity(0.08),
                    lineWidth: 1
                )
        )
    }

    private var visibleText: String {
        String(line.text.prefix(visibleCount))
    }

    private func startTyping() {
        typingTask?.cancel()
        guard engine.settings.typewriterEnabled else {
            visibleCount = line.text.count
            return
        }
        visibleCount = 0
        let total = line.text.count
        typingTask = Task { @MainActor in
            for index in 1...max(1, total) {
                if Task.isCancelled { return }
                visibleCount = index
                try? await Task.sleep(for: .milliseconds(24))
            }
        }
    }
}

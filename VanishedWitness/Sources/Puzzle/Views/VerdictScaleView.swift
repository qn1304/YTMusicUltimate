import SwiftUI

/// 심판의 방 — 정답 없는 저울 판결.
///
/// 지금까지 수집한 증거 세 장을 「알고 있었다」/「확신이 없었다」 접시에 나눠 올린다.
/// 어느 쪽으로 기울어도 문은 열린다. 기운 방향만이 엔딩을 가른다.
/// 증거를 올릴 때마다 심장박동(사운드·햅틱)이 커지고, 판결 확정 순간 완전한 정적이 온다.
struct VerdictScaleView: View {
    @Environment(GameEngine.self) private var engine
    let puzzle: PuzzleDefinition
    let config: VerdictConfig

    private enum Placement: Equatable {
        case none, left, right
    }

    @State private var placements: [String: Placement] = [:]
    @State private var expandedEvidence: String?
    @State private var showConfirm = false
    @State private var feedback: String?

    private var leftCount: Int { config.evidence.filter { placements[$0.id] == .left }.count }
    private var rightCount: Int { config.evidence.filter { placements[$0.id] == .right }.count }
    private var placedCount: Int { leftCount + rightCount }
    private var allPlaced: Bool { placedCount == config.evidence.count }
    private var isTied: Bool { leftCount == rightCount }

    /// 저울 기울기 각도 — 좌우 무게 차이에 비례
    private var tiltAngle: Double {
        Double(rightCount - leftCount) * 6.5
    }

    var body: some View {
        VStack(spacing: 22) {
            scaleView

            if let feedback {
                Text(feedback)
                    .font(Theme.caption)
                    .foregroundStyle(Theme.judgement.opacity(0.9))
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }

            evidenceList

            PrimaryButton(
                title: allPlaced && !isTied ? "판결을 내린다" : "모든 증거를 올려야 한다",
                prominent: allPlaced && !isTied
            ) {
                if isTied {
                    feedback = config.tieBreakText
                } else {
                    showConfirm = true
                }
            }
            .disabled(!allPlaced)
            .opacity(allPlaced ? 1 : 0.5)
        }
        .animation(.spring(duration: 0.7, bounce: 0.25), value: placements)
        .animation(.easeInOut(duration: 0.2), value: feedback)
        .confirmationDialog(config.confirmPrompt, isPresented: $showConfirm, titleVisibility: .visible) {
            Button(leftCount > rightCount ? config.leftLabel : config.rightLabel, role: .destructive) {
                confirmVerdict()
            }
            Button("아직…", role: .cancel) {}
        }
    }

    // MARK: - 저울

    private var scaleView: some View {
        VStack(spacing: 0) {
            // 기둥 상단
            Circle()
                .fill(Theme.judgement.opacity(0.8))
                .frame(width: 10, height: 10)

            // 들보
            ZStack {
                RoundedRectangle(cornerRadius: 3)
                    .fill(
                        LinearGradient(
                            colors: [Theme.judgement.opacity(0.6), Theme.gold.opacity(0.5)],
                            startPoint: .leading, endPoint: .trailing
                        )
                    )
                    .frame(height: 6)

                HStack {
                    plateView(label: config.leftLabel, count: leftCount, side: .left)
                        .offset(y: 46 + CGFloat(tiltAngle) * 1.8)
                    Spacer()
                    plateView(label: config.rightLabel, count: rightCount, side: .right)
                        .offset(y: 46 - CGFloat(tiltAngle) * 1.8)
                }
            }
            .rotationEffect(.degrees(tiltAngle))
            .frame(height: 30)

            // 기둥
            Rectangle()
                .fill(Theme.ink.opacity(0.25))
                .frame(width: 5, height: 96)
                .padding(.top, -6)
        }
        .padding(.top, 8)
        .padding(.bottom, 46)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(scaleA11yDescription)
    }

    private var scaleA11yDescription: String {
        if placedCount == 0 { return "저울. 아직 아무 증거도 올리지 않았습니다." }
        let direction = isTied ? "평형" : (leftCount > rightCount ? "「\(config.leftLabel)」 쪽으로 기울음" : "「\(config.rightLabel)」 쪽으로 기울음")
        return "저울. 왼쪽 \(leftCount)개, 오른쪽 \(rightCount)개. \(direction)."
    }

    private func plateView(label: String, count: Int, side: Placement) -> some View {
        VStack(spacing: 6) {
            // 접시 위 증거 토큰
            HStack(spacing: 3) {
                ForEach(config.evidence.filter { placements[$0.id] == side }) { evidence in
                    RoundedRectangle(cornerRadius: 2)
                        .fill(Theme.paper)
                        .frame(width: 14, height: 18)
                        .transition(.scale.combined(with: .opacity))
                }
            }
            .frame(height: 20)

            Ellipse()
                .fill(Theme.surfaceRaised)
                .frame(width: 92, height: 14)
                .overlay(Ellipse().strokeBorder(Theme.judgement.opacity(0.5), lineWidth: 1))

            Text(label)
                .font(Theme.font(11, .medium))
                .foregroundStyle(Theme.inkDim)
                .frame(width: 110)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    // MARK: - 증거 목록

    private var evidenceList: some View {
        VStack(spacing: 10) {
            ForEach(config.evidence) { evidence in
                evidenceCard(evidence)
            }
        }
    }

    private func evidenceCard(_ evidence: VerdictConfig.Evidence) -> some View {
        let placement = placements[evidence.id] ?? .none
        let isExpanded = expandedEvidence == evidence.id

        return VStack(alignment: .leading, spacing: 10) {
            Button {
                withAnimation(.easeInOut(duration: 0.25)) {
                    expandedEvidence = isExpanded ? nil : evidence.id
                }
                engine.audio.play(.tap)
            } label: {
                HStack {
                    Image(systemName: "doc.plaintext")
                        .foregroundStyle(Theme.gold)
                    Text(evidence.name)
                        .font(Theme.bodyMedium)
                        .foregroundStyle(Theme.ink)
                    Spacer()
                    Text(placementLabel(placement))
                        .font(Theme.caption)
                        .foregroundStyle(placement == .none ? Theme.inkDim : Theme.gold)
                    Image(systemName: isExpanded ? "chevron.up" : "chevron.down")
                        .font(.system(size: 12))
                        .foregroundStyle(Theme.inkDim)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(PressableButtonStyle())
            .accessibilityLabel("\(evidence.name), \(placementLabel(placement))")
            .accessibilityHint("증거의 양쪽 해석을 펼쳐 봅니다.")

            if isExpanded {
                VStack(alignment: .leading, spacing: 12) {
                    Text(evidence.detail)
                        .font(Theme.caption)
                        .foregroundStyle(Theme.inkDim)
                        .fixedSize(horizontal: false, vertical: true)

                    readingRow(title: config.leftLabel, text: evidence.leftReading)
                    readingRow(title: config.rightLabel, text: evidence.rightReading)

                    HStack(spacing: 8) {
                        placeButton("왼쪽 접시에", active: placement == .left) {
                            place(evidence.id, .left)
                        }
                        placeButton("오른쪽 접시에", active: placement == .right) {
                            place(evidence.id, .right)
                        }
                        if placement != .none {
                            placeButton("내려놓기", active: false) {
                                place(evidence.id, .none)
                            }
                        }
                    }
                }
                .transition(.opacity)
            }
        }
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(Theme.surfaceRaised)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .strokeBorder(
                    placement == .none ? Theme.ink.opacity(0.08) : Theme.gold.opacity(0.4),
                    lineWidth: 1
                )
        )
    }

    private func readingRow(title: String, text: String) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text("「\(title)」의 눈으로")
                .font(Theme.font(11, .semiBold))
                .foregroundStyle(Theme.gold.opacity(0.8))
            Text(text)
                .font(Theme.caption)
                .foregroundStyle(Theme.ink.opacity(0.85))
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private func placeButton(_ title: String, active: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(Theme.font(13, .medium))
                .foregroundStyle(active ? Theme.background : Theme.ink)
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(
                    Capsule().fill(active ? Theme.gold : Theme.background)
                )
        }
        .buttonStyle(PressableButtonStyle())
    }

    private func placementLabel(_ placement: Placement) -> String {
        switch placement {
        case .none: return "올리지 않음"
        case .left: return "왼쪽 접시"
        case .right: return "오른쪽 접시"
        }
    }

    private func place(_ id: String, _ placement: Placement) {
        placements[id] = placement
        feedback = nil
        engine.audio.play(.tap)
        engine.haptics.play(.lowPulse)
        engine.verdictTensionChanged(placedCount: placedCount, total: config.evidence.count)
    }

    private func confirmVerdict() {
        let verdict: Verdict = leftCount > rightCount ? .knew : .unsure
        engine.puzzleSolved(puzzle, verdict: verdict)
    }
}

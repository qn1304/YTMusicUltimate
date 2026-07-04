import SwiftUI

/// 수집한 증거(세 갈래의 기록) 열람 시트
struct EvidenceView: View {
    @Environment(GameEngine.self) private var engine
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack {
                Text("수집한 기록")
                    .font(Theme.sceneTitle)
                    .foregroundStyle(Theme.ink)
                Spacer()
                Button("닫기") { dismiss() }
                    .font(Theme.bodyMedium)
                    .foregroundStyle(Theme.gold)
            }

            if engine.evidenceItems.isEmpty {
                Text("아직 챙긴 기록이 없다.")
                    .font(Theme.body)
                    .foregroundStyle(Theme.inkDim)
                    .frame(maxWidth: .infinity, alignment: .center)
                    .padding(.vertical, 40)
            } else {
                ScrollView {
                    VStack(spacing: 12) {
                        ForEach(engine.evidenceItems) { item in
                            HStack(alignment: .top, spacing: 14) {
                                Image(systemName: "doc.plaintext")
                                    .font(.system(size: 20, weight: .light))
                                    .foregroundStyle(Theme.gold)
                                    .frame(width: 28)
                                VStack(alignment: .leading, spacing: 5) {
                                    Text(item.name)
                                        .font(Theme.bodyMedium)
                                        .foregroundStyle(Theme.ink)
                                    Text(item.detail)
                                        .font(Theme.caption)
                                        .foregroundStyle(Theme.inkDim)
                                        .fixedSize(horizontal: false, vertical: true)
                                }
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(16)
                            .background(
                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                    .fill(Theme.surfaceRaised)
                            )
                            .accessibilityElement(children: .combine)
                        }
                    }
                }
                .scrollBounceBehavior(.basedOnSize)
            }

            Spacer(minLength: 0)
        }
        .padding(24)
    }
}

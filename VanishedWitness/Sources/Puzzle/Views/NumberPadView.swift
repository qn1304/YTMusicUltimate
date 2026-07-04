import SwiftUI

/// 숫자 자물쇠·키패드 퍼즐이 공유하는 숫자 입력판
struct NumberPadView: View {
    let onDigit: (String) -> Void
    let onDelete: () -> Void

    private let rows: [[String]] = [
        ["1", "2", "3"],
        ["4", "5", "6"],
        ["7", "8", "9"],
        ["", "0", "⌫"]
    ]

    var body: some View {
        VStack(spacing: 10) {
            ForEach(rows, id: \.self) { row in
                HStack(spacing: 10) {
                    ForEach(row, id: \.self) { key in
                        if key.isEmpty {
                            Color.clear.frame(maxWidth: .infinity, minHeight: 54)
                        } else {
                            Button {
                                key == "⌫" ? onDelete() : onDigit(key)
                            } label: {
                                Text(key)
                                    .font(Theme.font(22, .medium))
                                    .foregroundStyle(Theme.ink)
                                    .frame(maxWidth: .infinity, minHeight: 54)
                                    .background(
                                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                                            .fill(Theme.surfaceRaised)
                                    )
                            }
                            .buttonStyle(PressableButtonStyle())
                            .accessibilityLabel(key == "⌫" ? "지우기" : key)
                        }
                    }
                }
            }
        }
    }
}

/// 입력한 자릿수를 보여주는 코드 슬롯
struct CodeSlotsView: View {
    let length: Int
    let entered: String
    var isError = false

    var body: some View {
        HStack(spacing: 12) {
            ForEach(0..<length, id: \.self) { index in
                let char: String = index < entered.count
                    ? String(Array(entered)[index])
                    : ""
                Text(char)
                    .font(Theme.font(26, .semiBold))
                    .foregroundStyle(isError ? Theme.judgement : Theme.ink)
                    .frame(width: 48, height: 60)
                    .background(
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .fill(Theme.background)
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .strokeBorder(
                                isError ? Theme.judgement.opacity(0.7) : Theme.gold.opacity(0.3),
                                lineWidth: 1
                            )
                    )
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("입력된 코드 \(entered.isEmpty ? "없음" : entered.map(String.init).joined(separator: " "))")
    }
}

import SwiftUI

extension Color {
    /// "#RRGGBB" 16진수 문자열로 색을 생성 (씬 팔레트 JSON 해석용)
    init(hex: String) {
        let cleaned = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var value: UInt64 = 0
        Scanner(string: cleaned).scanHexInt64(&value)
        let r = Double((value >> 16) & 0xFF) / 255
        let g = Double((value >> 8) & 0xFF) / 255
        let b = Double(value & 0xFF) / 255
        self.init(red: r, green: g, blue: b)
    }
}

extension ScenePalette {
    var backgroundColor: Color { Color(hex: background) }
    var midgroundColor: Color { Color(hex: midground) }
    var accentColor: Color { Color(hex: accent) }
    var fogColor: Color { Color(hex: fog) }
}

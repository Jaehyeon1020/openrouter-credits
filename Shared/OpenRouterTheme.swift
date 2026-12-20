import SwiftUI

/// OpenRouter 공식 대시보드의 다크 카드 스타일을 따른 색상 팔레트.
enum OpenRouterTheme {
    static let background = Color(red: 0.043, green: 0.051, blue: 0.055)   // #0B0D0E
    static let card = Color(red: 0.063, green: 0.071, blue: 0.075)         // #101213
    static let cardBorder = Color.white.opacity(0.09)
    static let primaryText = Color.white
    static let secondaryText = Color(red: 0.62, green: 0.65, blue: 0.67)   // #9EA6AB
    static let accent = Color(red: 0.56, green: 0.55, blue: 0.98)
}

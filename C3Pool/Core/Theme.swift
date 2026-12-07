import SwiftUI
import UIKit

// MARK: - 自适应颜色

extension UIColor {
    convenience init(hex: UInt32) {
        self.init(
            red: CGFloat((hex >> 16) & 0xFF) / 255.0,
            green: CGFloat((hex >> 8) & 0xFF) / 255.0,
            blue: CGFloat(hex & 0xFF) / 255.0,
            alpha: 1.0
        )
    }
}

extension Color {
    init(light: UInt32, dark: UInt32) {
        self.init(uiColor: UIColor { traits in
            UIColor(hex: traits.userInterfaceStyle == .dark ? dark : light)
        })
    }
}

// MARK: - 主题

enum Theme {
    /// 品牌主色（薄荷绿，用于强调与盈利）
    static let accent = Color(light: 0x00A99D, dark: 0x35D0A5)
    /// 图表辅色
    static let indigo = Color(light: 0x4F5BD5, dark: 0x8E97FF)

    static let bg = Color(light: 0xF2F4F8, dark: 0x0A0E15)
    static let card = Color(light: 0xFFFFFF, dark: 0x131A24)
    static let cardAlt = Color(light: 0xF7F9FC, dark: 0x18212D)
    static let stroke = Color(light: 0xE3E8F0, dark: 0x1F2A38)

    static let text = Color(light: 0x0E1620, dark: 0xE9EFF7)
    static let text2 = Color(light: 0x5B6B80, dark: 0x93A2B5)
    static let text3 = Color(light: 0x8B98A9, dark: 0x6C7B8F)

    static let danger = Color(light: 0xD92D20, dark: 0xFF7A6E)
    static let warn = Color(light: 0xB54708, dark: 0xFDB022)
    static let info = Color(light: 0x175CD3, dark: 0x7EA6FF)

    static let corner: CGFloat = 18
}

// MARK: - 常用修饰

extension View {
    /// 卡片容器
    func card(padding: CGFloat = 16) -> some View {
        self
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: Theme.corner, style: .continuous)
                    .fill(Theme.card)
            )
            .overlay(
                RoundedRectangle(cornerRadius: Theme.corner, style: .continuous)
                    .strokeBorder(Theme.stroke, lineWidth: 1)
            )
    }

    /// 等宽数字，避免刷新时数字跳动
    func monoDigits() -> some View {
        self.monospacedDigit()
    }
}

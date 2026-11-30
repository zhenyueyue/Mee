import SwiftUI

/// 1:1 复刻 Mee 宣传图的色彩、渐变、圆角与阴影体系
enum MeeTheme {
    // MARK: - 冰蓝主主题（首页 / 训练执行 / 庆祝 / 对话 / 形象定制上半区）
    static let skyBgTop = Color(hex: 0xF7FBFF)
    static let skyBgBottom = Color(hex: 0xEAF4FF)
    static let brandBlue = Color(hex: 0x2699FF)
    static let brandBlueDeep = Color(hex: 0x127DF5)
    static let brandBlueLight = Color(hex: 0x45ADFF)
    static let softBlueFill = Color(hex: 0xE8F4FF)
    static let softBlueBorder = Color(hex: 0xD2E8FF)
    static let greetingBlue = Color(hex: 0x67B3FF)
    static let ringYellow = Color(hex: 0xFFD426)

    // MARK: - 嫩绿趋势主题（图 4：身体响应 / 训练进展页）
    static let greenBgTop = Color(hex: 0xFBFFF4)
    static let greenBgBottom = Color(hex: 0xEFFCD9)
    static let vitalityGreen = Color(hex: 0x62C700)
    static let vitalityGreenSoft = Color(hex: 0xEAF7D1)

    // MARK: - 深棕暗黑火焰主题（图 5：连续打卡页）
    static let streakBgTop = Color(hex: 0x4F2708)
    static let streakBgMid = Color(hex: 0x241004)
    static let streakBgBottom = Color(hex: 0x120702)
    static let flameOrange = Color(hex: 0xFF8B2E)
    static let flameGlow = Color(hex: 0xFF6B1A)
    static let freezeIceBlue = Color(hex: 0x5CC0FF)
    static let streakCardFill = Color(hex: 0xFFFFFF).opacity(0.08)

    // MARK: - 形象定制深炭灰抽屉（图 7）
    static let drawerDark = Color(hex: 0x1E2326)
    static let drawerDivider = Color(hex: 0x2E353A)

    // MARK: - 基础文字与表面色
    static let textPrimary = Color(hex: 0x171A1F)
    static let textSecondary = Color(hex: 0x6B7684)
    static let cardWhite = Color.white
    static let optionIdleBg = Color(hex: 0xF2F6FA)

    // MARK: - 渐变
    static var skyBackground: LinearGradient {
        LinearGradient(colors: [skyBgTop, skyBgBottom], startPoint: .top, endPoint: .bottom)
    }

    static var heroCardGradient: LinearGradient {
        LinearGradient(colors: [brandBlueDeep, brandBlue, brandBlueLight], startPoint: .topLeading, endPoint: .bottomTrailing)
    }

    static var greenBackground: LinearGradient {
        LinearGradient(colors: [greenBgTop, greenBgBottom], startPoint: .top, endPoint: .bottom)
    }

    static var streakBackground: LinearGradient {
        LinearGradient(colors: [streakBgTop, streakBgMid, streakBgBottom], startPoint: .top, endPoint: .bottom)
    }

    // MARK: - 圆角
    static let cardRadius: CGFloat = 28
    static let sheetRadius: CGFloat = 34
    static let pillRadius: CGFloat = 22
}

extension Color {
    init(hex: UInt, alpha: Double = 1.0) {
        self.init(
            .sRGB,
            red: Double((hex >> 16) & 0xFF) / 255.0,
            green: Double((hex >> 8) & 0xFF) / 255.0,
            blue: Double(hex & 0xFF) / 255.0,
            opacity: alpha
        )
    }
}

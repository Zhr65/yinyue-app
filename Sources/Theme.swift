import SwiftUI

/// TuneFreeNext 4.3.9 视觉令牌：深灰黑底 #0E0B0E + 品红 #FF375F + 流体红晕。
enum Palette {
    static let accent = Color(red: 1.0, green: 0.216, blue: 0.373)      // #FF375F
    static let accentSoft = Color(red: 1.0, green: 0.42, blue: 0.52)
    static let codaAccent = Color(red: 0.925, green: 0.286, blue: 0.286) // #EC4949（tab / 登录沿用 Coda）
    static let ink = Color(red: 0.055, green: 0.043, blue: 0.055)       // #0E0B0E
    static let surface = Color.white.opacity(0.055)
    static let surfaceStrong = Color.white.opacity(0.10)
    static let hairline = Color.white.opacity(0.08)
    static let primary = Color.white
    static let secondary = Color(white: 0.62)
    static let tertiary = Color(white: 0.42)
    static let glow = Color(red: 1.0, green: 0.216, blue: 0.373)
    static let ice = glow

    /// 封面占位：TuneFree 的暗红棕斜向渐变。
    static let coverPlaceholder = [
        Color(red: 0.42, green: 0.16, blue: 0.19),
        Color(red: 0.22, green: 0.10, blue: 0.11),
        Color(red: 0.10, green: 0.06, blue: 0.07),
    ]

    enum Radius {
        static let chip: CGFloat = 999
        static let control: CGFloat = 14
        static let tile: CGFloat = 18
        static let hero: CGFloat = 22
        static let sheet: CGFloat = 26
    }

    enum Space {
        static let edge: CGFloat = 20
        static let gap: CGFloat = 12
        static let section: CGFloat = 28
    }

    enum R {
        static let badge: CGFloat = 8
        static let small: CGFloat = 12
        static let card: CGFloat = 16
        static let cover: CGFloat = 20
        static let panel: CGFloat = Radius.sheet
    }

    enum S {
        static let page: CGFloat = Space.edge
        static let section: CGFloat = Space.section
    }
}

enum TypeRole {
    static let display = Font.system(size: 32, weight: .bold)
    static let section = Font.system(size: 20, weight: .bold)
    static let title = Font.system(size: 15, weight: .semibold)
    static let body = Font.system(size: 14)
    static let meta = Font.system(size: 12)
    static let tag = Font.system(size: 10, weight: .semibold)

    static let pageTitle = display
    static let sectionTitle = section
    static let cardTitle = title
    static let caption = meta
    static let mono = tag
}

/// 平台色：网易云红 / QQ 绿 / 酷我橙（对齐 TuneFree「我的」页平台行）。
enum PlatformPalette {
    static func tint(_ code: String) -> Color {
        switch code {
        case "wy": return Color(red: 0.90, green: 0.08, blue: 0.18)
        case "qq": return Color(red: 0.16, green: 0.72, blue: 0.38)
        case "kw": return Color(red: 0.98, green: 0.62, blue: 0.08)
        case "qs": return Color(red: 0.28, green: 0.30, blue: 0.26)
        case "bd": return Color(red: 0.28, green: 0.48, blue: 0.62)
        default:  return Palette.accent
        }
    }

    static func gradient(_ code: String) -> [Color] {
        let t = tint(code)
        return [t, t.opacity(0.55), Color(red: 0.08, green: 0.06, blue: 0.07)]
    }

    static func name(_ code: String) -> String {
        switch code {
        case "wy": return "网易云音乐"
        case "qq": return "QQ 音乐"
        case "kw": return "酷我音乐"
        case "qs": return "汽水音乐"
        case "bd": return "波点音乐"
        case "gd": return "星海聚合"
        default: return code.uppercased()
        }
    }

    static func shortTag(_ code: String) -> String {
        switch code {
        case "wy": return "网易云"
        case "qq": return "QQ 音乐"
        case "kw": return "酷我"
        case "qs": return "汽水"
        case "gd": return "星海"
        default: return code.uppercased()
        }
    }
}

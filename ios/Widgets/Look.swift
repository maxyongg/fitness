import SwiftUI
import UIKit

/// The app's colours and faces (Matchday/Style.swift), for the widgets. The fonts are the
/// app's files, packed into this extension too (project.yml, Info.plist's UIAppFonts).
enum Look {
    static let ground = pair(0x0b100f, 0xeef0ea)
    static let surface = pair(0x131a18, 0xffffff)
    static let surface2 = pair(0x1a2320, 0xf3f5f0)
    static let ink = pair(0xeef2ec, 0x111816)
    static let ink2 = pair(0xaab5af, 0x47534e)
    static let ink3 = pair(0x6f7c76, 0x7a8580)
    static let accent = pair(0xb4f05a, 0x3b7a17)
    static let amber = pair(0xf2b33d, 0xb06f06)

    // The Sleep tab's stage colours (index.html, --s-*), dark then light.
    static let awake = pair(0xee6a4c, 0xd9502f)
    static let rem = pair(0x22aacb, 0x1690b5)
    static let core = pair(0x3d6ef0, 0x2b5cdc)
    static let deep = pair(0xb47ef7, 0xa678ee)

    static func stage(_ s: String) -> Color {
        switch s {
        case "awake": return awake
        case "rem": return rem
        case "deep": return deep
        default: return core
        }
    }

    /// Barlow Condensed, the page's headings.
    static func display(_ size: CGFloat, semibold: Bool = false) -> Font {
        .custom(semibold ? "BarlowCondensed-SemiBold" : "BarlowCondensed-Bold", size: size)
    }

    /// IBM Plex Mono, the page's labels and numbers.
    static func mono(_ size: CGFloat, _ weight: Font.Weight = .regular) -> Font {
        let name = weight == .semibold || weight == .bold ? "IBMPlexMono-SemiBold"
            : weight == .medium ? "IBMPlexMono-Medium" : "IBMPlexMono-Regular"
        return .custom(name, size: size)
    }

    private static func pair(_ dark: UInt32, _ light: UInt32) -> Color {
        Color(uiColor: UIColor { $0.userInterfaceStyle == .light ? rgb(light) : rgb(dark) })
    }

    private static func rgb(_ v: UInt32) -> UIColor {
        UIColor(red: CGFloat((v >> 16) & 0xff) / 255, green: CGFloat((v >> 8) & 0xff) / 255,
                blue: CGFloat(v & 0xff) / 255, alpha: 1)
    }
}

/// A small capitals label, as the page's .mono uppercase lines.
struct Caps: View {
    let text: String
    var size: CGFloat = 11
    var color: Color = Look.ink3

    init(_ text: String, size: CGFloat = 11, color: Color = Look.ink3) {
        self.text = text
        self.size = size
        self.color = color
    }

    var body: some View {
        Text(text.uppercased())
            .font(Look.mono(size, .medium))
            .kerning(size * 0.08)
            .foregroundStyle(color)
            .lineLimit(1)
            .minimumScaleFactor(0.7)
    }
}

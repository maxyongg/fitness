import UIKit

/// The page's look, for the app's own screens: its colours (index.html's :root, dark, and
/// its prefers-color-scheme: light block) and its two typefaces, bundled in Fonts/.
enum Style {
    static let ground = pair(0x0b100f, 0xeef0ea)
    static let surface = pair(0x131a18, 0xffffff)
    static let surface2 = pair(0x1a2320, 0xf3f5f0)
    static let ink = pair(0xeef2ec, 0x111816)
    static let ink2 = pair(0xaab5af, 0x47534e)
    static let ink3 = pair(0x6f7c76, 0x7a8580)
    static let rule = pair(0x232e2a, 0xdde2da)
    static let rule2 = pair(0x33423d, 0xc9d0c6)
    static let accent = pair(0xb4f05a, 0x3b7a17)
    static let accentInk = pair(0x0b100f, 0xffffff)
    static let accentSoft = pair(0xb4f05a, 0x3b7a17, dark: 0.13, light: 0.11)
    static let amber = pair(0xf2b33d, 0xb06f06)
    static let amberSoft = pair(0xf2b33d, 0xb06f06, dark: 0.13, light: 0.11)
    static let red = pair(0xff6b57, 0xc23b26)

    /// Barlow Condensed, the page's headings (--font-d).
    static func display(_ size: CGFloat, semibold: Bool = false) -> UIFont {
        UIFont(name: semibold ? "BarlowCondensed-SemiBold" : "BarlowCondensed-Bold", size: size)
            ?? .systemFont(ofSize: size, weight: .bold)
    }

    /// IBM Plex Mono, the page's labels and numbers (--font-m).
    static func mono(_ size: CGFloat, _ weight: UIFont.Weight = .regular) -> UIFont {
        let w = weight.rawValue
        let name = w >= UIFont.Weight.semibold.rawValue ? "IBMPlexMono-SemiBold"
            : w >= UIFont.Weight.medium.rawValue ? "IBMPlexMono-Medium" : "IBMPlexMono-Regular"
        return UIFont(name: name, size: size) ?? .monospacedSystemFont(ofSize: size, weight: weight)
    }

    /// The system face, the page's body text (--font-b).
    static func body(_ size: CGFloat, _ weight: UIFont.Weight = .regular) -> UIFont {
        .systemFont(ofSize: size, weight: weight)
    }

    /// Small capitals with the page's letter spacing: its .mono uppercase labels.
    static func caps(_ text: String, _ font: UIFont, _ color: UIColor, kern: CGFloat = 1.1) -> NSAttributedString {
        NSAttributedString(string: text.uppercased(), attributes: [.font: font, .foregroundColor: color, .kern: kern])
    }

    /// Running text at the page's line height.
    static func text(_ text: String, _ font: UIFont, _ color: UIColor, lineHeight: CGFloat = 1.4) -> NSAttributedString {
        let para = NSMutableParagraphStyle()
        para.lineHeightMultiple = lineHeight
        return NSAttributedString(string: text, attributes: [.font: font, .foregroundColor: color, .paragraphStyle: para])
    }

    static func label(_ font: UIFont, _ color: UIColor, lines: Int = 0) -> UILabel {
        let l = UILabel()
        l.font = font
        l.textColor = color
        l.numberOfLines = lines
        return l
    }

    static func stack(_ axis: NSLayoutConstraint.Axis, _ spacing: CGFloat, _ views: [UIView] = []) -> UIStackView {
        let s = UIStackView(arrangedSubviews: views)
        s.axis = axis
        s.spacing = spacing
        return s
    }

    private static func pair(_ dark: UInt32, _ light: UInt32, dark da: CGFloat = 1, light la: CGFloat = 1) -> UIColor {
        UIColor { traits in
            traits.userInterfaceStyle == .light ? UIColor(hex: light, alpha: la) : UIColor(hex: dark, alpha: da)
        }
    }
}

/// A card: the page's .block and .slot. Its border follows light and dark.
class CardView: UIView {
    var border: UIColor = Style.rule { didSet { applyBorder() } }

    override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = Style.surface
        layer.cornerRadius = 12
        layer.cornerCurve = .continuous
        layer.borderWidth = 1
        applyBorder()
        registerForTraitChanges([UITraitUserInterfaceStyle.self], action: #selector(applyBorder))
    }

    required init?(coder: NSCoder) { return nil }

    @objc private func applyBorder() {
        layer.borderColor = border.resolvedColor(with: traitCollection).cgColor
    }
}

extension UIColor {
    convenience init(hex: UInt32, alpha: CGFloat = 1) {
        self.init(red: CGFloat((hex >> 16) & 0xff) / 255, green: CGFloat((hex >> 8) & 0xff) / 255,
                  blue: CGFloat(hex & 0xff) / 255, alpha: alpha)
    }
}

extension UIView {
    /// Pins to the edges of `other` (its margins if `inset`).
    func pin(to other: UIView, inset: UIEdgeInsets = .zero) {
        translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            topAnchor.constraint(equalTo: other.topAnchor, constant: inset.top),
            bottomAnchor.constraint(equalTo: other.bottomAnchor, constant: -inset.bottom),
            leadingAnchor.constraint(equalTo: other.leadingAnchor, constant: inset.left),
            trailingAnchor.constraint(equalTo: other.trailingAnchor, constant: -inset.right),
        ])
    }
}

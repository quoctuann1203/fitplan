import SwiftUI

#if canImport(UIKit)
    import UIKit
#elseif canImport(AppKit)
    import AppKit
#endif

/// Color tokens (docs/design-system.md §2). Features use only these, never literal colors.
public enum FitColor {
    /// The single accent: primary buttons, selection, links, progress rings.
    public static let accent = Color(light: 0x0E9F6E, dark: 0x34D399)
    /// Content drawn on top of `accent`. White in light mode; near-black in dark mode,
    /// because white on #34D399 is only ~1.9:1.
    public static let onAccent = Color(light: 0xFFFFFF, dark: 0x05261A)

    public static let background = system(.groupedBackground)
    public static let surface = system(.secondaryGroupedBackground)
    public static let textPrimary = system(.label)
    public static let textSecondary = system(.secondaryLabel)
    public static let separator = system(.separator)
    /// Neutral fill for tracks, placeholders and disabled controls.
    public static let fill = system(.tertiaryFill)

    public static let positive = system(.green)
    public static let warning = system(.orange)
    public static let negative = system(.red)

    public static let chartWaist = accent
    public static let chartWeight = system(.indigo)
    public static let chartBodyFat = system(.orange)

    /// Text and icons drawn over video thumbnails, always on top of `mediaScrim`.
    public static let onMedia = Color(light: 0xFFFFFF, dark: 0xFFFFFF)
    /// Dark backdrop behind video and under text on thumbnails (used with opacity gradients).
    public static let mediaScrim = Color(light: 0x000000, dark: 0x000000)
}

// MARK: - Platform plumbing

private enum SystemColor {
    case groupedBackground, secondaryGroupedBackground, label, secondaryLabel, separator
    case tertiaryFill, green, orange, red, indigo
}

private func system(_ color: SystemColor) -> Color {
    #if canImport(UIKit)
        let ui: UIColor =
            switch color {
            case .groupedBackground: .systemGroupedBackground
            case .secondaryGroupedBackground: .secondarySystemGroupedBackground
            case .label: .label
            case .secondaryLabel: .secondaryLabel
            case .separator: .separator
            case .tertiaryFill: .tertiarySystemFill
            case .green: .systemGreen
            case .orange: .systemOrange
            case .red: .systemRed
            case .indigo: .systemIndigo
            }
        return Color(uiColor: ui)
    #else
        let ns: NSColor =
            switch color {
            case .groupedBackground: .windowBackgroundColor
            case .secondaryGroupedBackground: .controlBackgroundColor
            case .label: .labelColor
            case .secondaryLabel: .secondaryLabelColor
            case .separator: .separatorColor
            case .tertiaryFill: .quaternaryLabelColor
            case .green: .systemGreen
            case .orange: .systemOrange
            case .red: .systemRed
            case .indigo: .systemIndigo
            }
        return Color(nsColor: ns)
    #endif
}

extension Color {
    /// A color that resolves to `light` or `dark` (0xRRGGBB) with the current appearance.
    init(light: UInt32, dark: UInt32) {
        #if canImport(UIKit)
            self.init(
                uiColor: UIColor { traits in
                    UIColor(rgb: traits.userInterfaceStyle == .dark ? dark : light)
                })
        #else
            self.init(
                nsColor: NSColor(name: nil) { appearance in
                    let isDark = appearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
                    return NSColor(rgb: isDark ? dark : light)
                })
        #endif
    }
}

#if canImport(UIKit)
    extension UIColor {
        fileprivate convenience init(rgb: UInt32) {
            self.init(
                red: CGFloat((rgb >> 16) & 0xFF) / 255, green: CGFloat((rgb >> 8) & 0xFF) / 255,
                blue: CGFloat(rgb & 0xFF) / 255, alpha: 1)
        }
    }
#else
    extension NSColor {
        fileprivate convenience init(rgb: UInt32) {
            self.init(
                srgbRed: CGFloat((rgb >> 16) & 0xFF) / 255, green: CGFloat((rgb >> 8) & 0xFF) / 255,
                blue: CGFloat(rgb & 0xFF) / 255, alpha: 1)
        }
    }
#endif

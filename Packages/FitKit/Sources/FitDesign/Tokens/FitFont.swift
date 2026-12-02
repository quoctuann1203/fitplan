import SwiftUI

/// Typography tokens. All are system text styles, so they follow Dynamic Type.
/// `screenTitle` is the navigation bar large title: use `.navigationTitle`, not a font.
public enum FitFont {
    public static let sectionTitle = Font.title3.weight(.semibold)
    public static let cardTitle = Font.headline
    public static let body = Font.body
    /// Pair with `FitColor.textSecondary`.
    public static let caption = Font.footnote
    public static let metricHero = Font.system(.largeTitle, design: .rounded).bold()
        .monospacedDigit()
    public static let metricValue = Font.system(.title2, design: .rounded).weight(.semibold)
        .monospacedDigit()
    /// Pair with `FitColor.textSecondary`.
    public static let metricUnit = Font.subheadline
    /// One headline per full-screen intro (Onboarding welcome). Not for navigation titles.
    public static let heroTitle = Font.largeTitle.bold()
    /// Symbol inside a hero icon tile.
    public static let heroIcon = Font.system(.largeTitle).weight(.semibold)
    /// Label inside primary/secondary buttons.
    public static let button = Font.headline
}

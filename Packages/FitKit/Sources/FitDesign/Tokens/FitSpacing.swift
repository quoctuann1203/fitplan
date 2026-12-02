import CoreGraphics

/// Spacing scale. Screen side margin = `l`, between cards = `m`, between groups = `xl`.
public enum FitSpacing {
    public static let xs: CGFloat = 4
    public static let s: CGFloat = 8
    public static let m: CGFloat = 12
    public static let l: CGFloat = 16
    public static let xl: CGFloat = 24
    public static let xxl: CGFloat = 32
}

/// Corner radii. Always used with `.continuous`; chips are `Capsule`.
public enum FitRadius {
    public static let card: CGFloat = 16
    public static let control: CGFloat = 12
}

/// Minimum sizes.
public enum FitSize {
    /// Minimum touch target, both dimensions.
    public static let minTapTarget: CGFloat = 44
    /// Minimum height of primary and secondary buttons.
    public static let buttonHeight: CGFloat = 50
    /// Width of the icon column in a list of `Label`s, so texts line up whatever the symbol's
    /// own width. Wrap in `@ScaledMetric(relativeTo: .body)`.
    public static let iconColumn: CGFloat = 28
}

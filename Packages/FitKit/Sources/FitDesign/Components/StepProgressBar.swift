// Mẫu: component — thanh tiến độ bước cho luồng nhiều bước mẫu E (Onboarding).
import SwiftUI

/// Segmented step indicator with "Bước x/y" underneath.
public struct StepProgressBar: View {
    private let current: Int
    private let total: Int
    @ScaledMetric(relativeTo: .footnote) private var barHeight: CGFloat = 4

    /// - Parameters:
    ///   - current: 1-based step number.
    ///   - total: number of steps.
    public init(current: Int, total: Int) {
        self.total = max(total, 1)
        self.current = min(max(current, 1), self.total)
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: FitSpacing.s) {
            HStack(spacing: FitSpacing.xs) {
                ForEach(1...total, id: \.self) { step in
                    Capsule()
                        .fill(step <= current ? FitColor.accent : FitColor.fill)
                        .frame(height: barHeight)
                }
            }
            .animation(.snappy, value: current)
            Text("Bước \(current)/\(total)")
                .contentTransition(.numericText(value: Double(current)))
                .animation(.snappy, value: current)
                .font(FitFont.caption)
                .foregroundStyle(FitColor.textSecondary)
        }
        // Usually pinned at the top; cap like BottomActionBar so it never fills a small screen.
        .dynamicTypeSize(...DynamicTypeSize.accessibility1)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Bước \(current) trên \(total)")
    }
}

private struct StepProgressBarSample: View {
    var body: some View {
        FitScreen {
            StepProgressBar(current: 1, total: 4)
            StepProgressBar(current: 3, total: 4)
            StepProgressBar(current: 4, total: 4)
        }
    }
}

#Preview("Light") { StepProgressBarSample() }
#Preview("Dark") { StepProgressBarSample().preferredColorScheme(.dark) }
#Preview("A11y 3") { StepProgressBarSample().dynamicTypeSize(.accessibility3) }

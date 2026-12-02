// Mẫu: component — vòng tiến độ trong mẫu A (buổi trong tuần, % mục tiêu).
import SwiftUI

/// Accent ring on a neutral track with a value and caption in the middle.
public struct ProgressRing: View {
    private let progress: Double
    private let value: String
    private let caption: String?
    private let accessibilityLabel: String
    @ScaledMetric(relativeTo: .title2) private var diameter: CGFloat = 96
    @ScaledMetric(relativeTo: .title2) private var lineWidth: CGFloat = 10

    /// - Parameters:
    ///   - progress: 0...1, clamped.
    ///   - value: centre text, e.g. "3/5".
    ///   - caption: small text under the value, e.g. "buổi".
    ///   - accessibilityLabel: what the ring measures, e.g. "Buổi tập tuần này".
    public init(progress: Double, value: String, caption: String? = nil, accessibilityLabel: String)
    {
        self.progress = min(max(progress, 0), 1)
        self.value = value
        self.caption = caption
        self.accessibilityLabel = accessibilityLabel
    }

    public var body: some View {
        ZStack {
            // Inset by half the line so the stroke stays inside the frame (a centred stroke
            // spills lineWidth/2 past it, into the card padding at large sizes).
            Circle().inset(by: lineWidth / 2).stroke(FitColor.fill, lineWidth: lineWidth)
            Circle()
                .inset(by: lineWidth / 2)
                .trim(from: 0, to: progress)
                .stroke(FitColor.accent, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                .rotationEffect(.degrees(-90))
            VStack(spacing: 0) {
                Text(value)
                    .font(FitFont.metricValue)
                    .foregroundStyle(FitColor.textPrimary)
                    .minimumScaleFactor(0.5)
                    .lineLimit(1)
                if let caption {
                    Text(caption)
                        .font(FitFont.caption)
                        .foregroundStyle(FitColor.textSecondary)
                        .lineLimit(1)
                }
            }
            .padding(lineWidth * 1.5)
        }
        // Shrinks to fit narrow screens at large text sizes instead of overflowing.
        .frame(maxWidth: diameter, maxHeight: diameter)
        .aspectRatio(1, contentMode: .fit)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityLabel)
        .accessibilityValue(
            "\(value)\(caption.map { " \($0)" } ?? ""), \(Int((progress * 100).rounded()))%")
    }
}

private struct ProgressRingSample: View {
    var body: some View {
        FitScreen {
            HStack(spacing: FitSpacing.l) {
                ProgressRing(
                    progress: 0, value: "0/5", caption: "buổi", accessibilityLabel: "Buổi tập")
                ProgressRing(
                    progress: 0.6, value: "3/5", caption: "buổi", accessibilityLabel: "Buổi tập")
                ProgressRing(progress: 1, value: "100%", accessibilityLabel: "Mục tiêu")
            }
        }
    }
}

#Preview("Light") { ProgressRingSample() }
#Preview("Dark") { ProgressRingSample().preferredColorScheme(.dark) }
#Preview("A11y 3") { ProgressRingSample().dynamicTypeSize(.accessibility3) }

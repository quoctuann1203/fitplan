// Mẫu: component — hẹn giờ nghỉ trong Workout Player (mẫu E).
import SwiftUI

/// Rest timer driven by an absolute `endsAt` (never a counting Timer), so it stays correct
/// across backgrounding. Shows "Hết giờ" once `endsAt` has passed.
public struct CircularTimer: View {
    private let endsAt: Date
    private let duration: TimeInterval
    @ScaledMetric(relativeTo: .largeTitle) private var diameter: CGFloat = 220
    @ScaledMetric(relativeTo: .largeTitle) private var lineWidth: CGFloat = 14

    /// - Parameters:
    ///   - endsAt: when the rest ends.
    ///   - duration: full length of the rest, for the ring proportion.
    public init(endsAt: Date, duration: TimeInterval) {
        self.endsAt = endsAt
        self.duration = max(duration, 1)
    }

    public var body: some View {
        TimelineView(.periodic(from: .now, by: 0.25)) { context in
            let remaining = max(0, endsAt.timeIntervalSince(context.date))
            let isDone = remaining == 0
            ZStack {
                Circle().stroke(FitColor.fill, lineWidth: lineWidth)
                Circle()
                    .trim(from: 0, to: remaining / duration)
                    .stroke(
                        FitColor.accent, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round)
                    )
                    .rotationEffect(.degrees(-90))
                VStack(spacing: FitSpacing.xs) {
                    Image(systemName: isDone ? FitIcon.completed : FitIcon.rest)
                        .font(FitFont.cardTitle)
                        .foregroundStyle(isDone ? FitColor.positive : FitColor.textSecondary)
                    Text(isDone ? "Hết giờ" : FitFormat.timer(remaining))
                        .font(FitFont.metricHero)
                        .foregroundStyle(FitColor.textPrimary)
                        .contentTransition(.numericText(countsDown: true))
                        .lineLimit(1)
                        .minimumScaleFactor(0.5)
                    Text(isDone ? "Sẵn sàng hiệp tiếp" : "Nghỉ")
                        .font(FitFont.caption)
                        .foregroundStyle(FitColor.textSecondary)
                        .multilineTextAlignment(.center)
                }
                .padding(lineWidth * 2)
            }
            // Shrinks to fit narrow screens at large text sizes instead of overflowing.
            .frame(maxWidth: diameter, maxHeight: diameter)
            .aspectRatio(1, contentMode: .fit)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Thời gian nghỉ")
            .accessibilityValue(isDone ? "Hết giờ" : "còn \(FitFormat.timer(remaining))")
        }
    }
}

private struct CircularTimerSample: View {
    var body: some View {
        FitScreen {
            CircularTimer(endsAt: .now.addingTimeInterval(75), duration: 90)
                .frame(maxWidth: .infinity)
            CircularTimer(endsAt: .now.addingTimeInterval(-5), duration: 90)
                .frame(maxWidth: .infinity)
        }
    }
}

#Preview("Light") { CircularTimerSample() }
#Preview("Dark") { CircularTimerSample().preferredColorScheme(.dark) }
#Preview("A11y 3") { CircularTimerSample().dynamicTypeSize(.accessibility3) }

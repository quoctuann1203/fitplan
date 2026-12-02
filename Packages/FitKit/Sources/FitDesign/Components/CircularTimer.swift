// Mẫu: component — đếm ngược trong Workout Player (mẫu E): giờ nghỉ và động tác tính giờ.
import SwiftUI

/// Countdown driven by an absolute `endsAt` (never a counting Timer), so it stays correct
/// across backgrounding. Shows "Hết giờ" once `endsAt` has passed.
public struct CircularTimer: View {
    private let endsAt: Date
    private let duration: TimeInterval
    private let caption: String
    private let finishedCaption: String
    private let systemImage: String
    private let label: String
    private let pausedRemaining: TimeInterval?
    @ScaledMetric(relativeTo: .largeTitle) private var diameter: CGFloat = 220
    @ScaledMetric(relativeTo: .largeTitle) private var lineWidth: CGFloat = 14

    /// - Parameters:
    ///   - endsAt: when the countdown ends.
    ///   - duration: full length, for the ring proportion.
    ///   - caption: under the number while running ("Nghỉ", "Giữ").
    ///   - finishedCaption: under "Hết giờ".
    ///   - systemImage: symbol above the number while running.
    ///   - accessibilityLabel: what is being timed.
    ///   - pausedRemaining: non-nil freezes the ring at this many seconds left.
    public init(
        endsAt: Date, duration: TimeInterval, caption: String = "Nghỉ",
        finishedCaption: String = "Sẵn sàng hiệp tiếp", systemImage: String = FitIcon.rest,
        accessibilityLabel: String = "Thời gian nghỉ", pausedRemaining: TimeInterval? = nil
    ) {
        self.endsAt = endsAt
        self.duration = max(duration, 1)
        self.caption = caption
        self.finishedCaption = finishedCaption
        self.systemImage = systemImage
        self.label = accessibilityLabel
        self.pausedRemaining = pausedRemaining
    }

    public var body: some View {
        TimelineView(.periodic(from: .now, by: 0.25)) { context in
            let remaining = max(0, pausedRemaining ?? endsAt.timeIntervalSince(context.date))
            let isDone = remaining == 0
            ZStack {
                // Inset by half the line so the stroke stays inside the frame.
                Circle().inset(by: lineWidth / 2).stroke(FitColor.fill, lineWidth: lineWidth)
                Circle().inset(by: lineWidth / 2)
                    .trim(from: 0, to: remaining / duration)
                    .stroke(
                        FitColor.accent, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round)
                    )
                    .rotationEffect(.degrees(-90))
                VStack(spacing: FitSpacing.xs) {
                    Image(systemName: isDone ? FitIcon.completed : systemImage)
                        .font(FitFont.cardTitle)
                        .foregroundStyle(isDone ? FitColor.positive : FitColor.textSecondary)
                    Text(isDone ? "Hết giờ" : FitFormat.timer(remaining))
                        .font(FitFont.metricHero)
                        .foregroundStyle(FitColor.textPrimary)
                        .contentTransition(.numericText(countsDown: true))
                        .lineLimit(1)
                        .minimumScaleFactor(0.5)
                    Text(isDone ? finishedCaption : caption)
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
            .accessibilityLabel(label)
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
            CircularTimer(
                endsAt: .now, duration: 30, caption: "Đã tạm dừng", systemImage: FitIcon.pause,
                accessibilityLabel: "Thời gian còn lại", pausedRemaining: 18
            )
            .frame(maxWidth: .infinity)
        }
    }
}

#Preview("Light") { CircularTimerSample() }
#Preview("Dark") { CircularTimerSample().preferredColorScheme(.dark) }
#Preview("A11y 3") { CircularTimerSample().dynamicTypeSize(.accessibility3) }

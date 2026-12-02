// Mẫu: component — thẻ buổi tập trong mẫu A (Hôm nay) và C (chi tiết).
import SwiftUI

/// Workout session card: title, optional date, duration, exercise count, status chip.
public struct WorkoutCard: View {
    private let title: String
    private let dateText: String?
    private let minutes: Int
    private let exerciseCount: Int
    private let status: FitChip.Kind?
    @Environment(\.dynamicTypeSize) private var typeSize

    /// - Parameter dateText: already formatted, e.g. `FitFormat.day(date)`.
    public init(
        title: String, dateText: String? = nil, minutes: Int, exerciseCount: Int,
        status: FitChip.Kind? = nil
    ) {
        self.title = title
        self.dateText = dateText
        self.minutes = minutes
        self.exerciseCount = exerciseCount
        self.status = status
    }

    public var body: some View {
        FitCard {
            let header =
                typeSize.isAccessibilitySize
                ? AnyLayout(VStackLayout(alignment: .leading, spacing: FitSpacing.s))
                : AnyLayout(HStackLayout(alignment: .top, spacing: FitSpacing.s))
            header {
                VStack(alignment: .leading, spacing: FitSpacing.xs) {
                    if let dateText {
                        Text(dateText)
                            .font(FitFont.caption)
                            .foregroundStyle(FitColor.textSecondary)
                    }
                    Text(title)
                        .font(FitFont.cardTitle)
                        .foregroundStyle(FitColor.textPrimary)
                }
                if !typeSize.isAccessibilitySize { Spacer(minLength: 0) }
                if let status { FitChip(status) }
            }
            ViewThatFits(in: .horizontal) {
                HStack(spacing: FitSpacing.l) { details }
                VStack(alignment: .leading, spacing: FitSpacing.xs) { details }
            }
            .font(FitFont.caption)
            .foregroundStyle(FitColor.textSecondary)
        }
        .accessibilityElement(children: .combine)
    }

    @ViewBuilder private var details: some View {
        Label(FitFormat.minutes(minutes), systemImage: FitIcon.duration)
        Label(FitFormat.exerciseCount(exerciseCount), systemImage: FitIcon.exercise)
    }
}

private struct WorkoutCardSample: View {
    var body: some View {
        FitScreen {
            WorkoutCard(title: "Toàn thân A", dateText: "T2, 8/12", minutes: 45, exerciseCount: 6)
            WorkoutCard(
                title: "Toàn thân B", dateText: "T4, 10/12", minutes: 40, exerciseCount: 5,
                status: .completed)
            WorkoutCard(title: "Toàn thân A", minutes: 30, exerciseCount: 6, status: .deload)
            WorkoutCard(
                title: "Kiểm tra thể lực", minutes: 15, exerciseCount: 3, status: .fitnessTest)
            WorkoutCard(title: "Toàn thân B", minutes: 40, exerciseCount: 5, status: .missed)
        }
    }
}

#Preview("Light") { WorkoutCardSample() }
#Preview("Dark") { WorkoutCardSample().preferredColorScheme(.dark) }
#Preview("A11y 3") { WorkoutCardSample().dynamicTypeSize(.accessibility3) }

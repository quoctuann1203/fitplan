// Mẫu: component — ô một ngày trong lưới lộ trình Ngày 1…84 (tab Lịch, mẫu A).
import SwiftUI

/// One day of the program grid: the day number over a small status symbol. Completed days are
/// filled with the accent; today has an accent outline; rest days are quiet (no fill, no icon).
public struct DayCell: View {
    public enum Status: Sendable, CaseIterable {
        case rest, planned, test, completed, missed

        var title: String {
            switch self {
            case .rest: "nghỉ"
            case .planned: "có buổi tập"
            case .test: "kiểm tra thể lực"
            case .completed: "hoàn thành"
            case .missed: "bỏ lỡ"
            }
        }
    }

    private let number: Int
    private let status: Status
    private let isToday: Bool
    @ScaledMetric(relativeTo: .headline) private var outline: CGFloat = 2

    public init(number: Int, status: Status, isToday: Bool = false) {
        self.number = number
        self.status = status
        self.isToday = isToday
    }

    public var body: some View {
        let shape = RoundedRectangle(cornerRadius: FitRadius.control, style: .continuous)
        VStack(spacing: FitSpacing.xs) {
            Text(FitFormat.integer(number))
                .font(FitFont.cardTitle.monospacedDigit())
                .foregroundStyle(numberColor)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
            Image(systemName: icon)
                .font(FitFont.caption)
                .foregroundStyle(iconColor)
                .opacity(status == .rest ? 0 : 1)
        }
        .frame(maxWidth: .infinity, minHeight: FitSize.minTapTarget)
        .padding(.vertical, FitSpacing.s)
        .background(background, in: shape)
        .overlay {
            if isToday {
                shape.inset(by: outline / 2).stroke(FitColor.accent, lineWidth: outline)
            }
        }
        .contentShape(shape)
        // Seven cells share one row; past this size the numbers no longer fit.
        .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(
            "Ngày \(number), \(status.title)\(isToday ? ", hôm nay" : "")")
    }

    private var icon: String {
        switch status {
        case .rest: FitIcon.rest
        case .planned: FitIcon.exercise
        case .test: FitIcon.fitnessTest
        case .completed: FitIcon.done
        case .missed: FitIcon.missed
        }
    }

    private var background: Color {
        switch status {
        case .completed: FitColor.accent
        case .rest: .clear
        default: FitColor.surface
        }
    }

    private var numberColor: Color {
        switch status {
        case .completed: FitColor.onAccent
        case .rest, .missed: FitColor.textSecondary
        default: isToday ? FitColor.accent : FitColor.textPrimary
        }
    }

    private var iconColor: Color {
        switch status {
        case .completed: FitColor.onAccent
        case .missed: FitColor.negative
        default: FitColor.accent
        }
    }
}

private struct DayCellSample: View {
    var body: some View {
        FitScreen {
            HStack(spacing: FitSpacing.xs) {
                DayCell(number: 1, status: .completed)
                DayCell(number: 2, status: .rest)
                DayCell(number: 3, status: .missed)
                DayCell(number: 4, status: .rest)
                DayCell(number: 5, status: .planned, isToday: true)
                DayCell(number: 6, status: .rest, isToday: false)
                DayCell(number: 28, status: .test)
            }
        }
    }
}

#Preview("Light") { DayCellSample() }
#Preview("Dark") { DayCellSample().preferredColorScheme(.dark) }
#Preview("A11y 3") { DayCellSample().dynamicTypeSize(.accessibility3) }

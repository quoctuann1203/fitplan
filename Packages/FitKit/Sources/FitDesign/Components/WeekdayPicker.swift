// Mẫu: component — chọn thứ tập trong tuần, dùng trong mẫu D/E (Onboarding, sửa hồ sơ).
import SwiftUI

/// Pick training days, Monday first. Once `maxCount` days are picked, the rest are disabled.
/// Values are `Calendar` weekday numbers: 1 = Sunday, 2 = Monday … 7 = Saturday.
public struct WeekdayPicker: View {
    @Binding private var selection: Set<Int>
    private let maxCount: Int
    @ScaledMetric(relativeTo: .body) private var cellSize: CGFloat = FitSize.minTapTarget
    @Environment(\.dynamicTypeSize) private var typeSize

    /// One row of seven at normal sizes (so the week reads as a week); wraps at accessibility
    /// sizes where seven cells no longer fit.
    private var columns: [GridItem] {
        if typeSize.isAccessibilitySize {
            return [GridItem(.adaptive(minimum: cellSize), spacing: FitSpacing.s)]
        }
        return Array(repeating: GridItem(.flexible(), spacing: FitSpacing.xs), count: 7)
    }

    /// Monday-first order with short labels.
    static let days: [(weekday: Int, short: String, long: String)] = [
        (2, "T2", "Thứ Hai"), (3, "T3", "Thứ Ba"), (4, "T4", "Thứ Tư"), (5, "T5", "Thứ Năm"),
        (6, "T6", "Thứ Sáu"), (7, "T7", "Thứ Bảy"), (1, "CN", "Chủ Nhật"),
    ]

    public init(selection: Binding<Set<Int>>, maxCount: Int) {
        self._selection = selection
        self.maxCount = maxCount
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: FitSpacing.s) {
            LazyVGrid(columns: columns, spacing: FitSpacing.s) {
                ForEach(Self.days, id: \.weekday) { day in
                    dayButton(day)
                }
            }
            .animation(.snappy(duration: 0.2), value: selection)
            Text("Đã chọn \(selection.count)/\(maxCount) ngày")
                .contentTransition(.numericText(value: Double(selection.count)))
                .font(FitFont.caption)
                .foregroundStyle(FitColor.textSecondary)
        }
    }

    private func dayButton(_ day: (weekday: Int, short: String, long: String)) -> some View {
        let isSelected = selection.contains(day.weekday)
        let isEnabled = isSelected || selection.count < maxCount
        return Button {
            if isSelected {
                selection.remove(day.weekday)
            } else if isEnabled {
                selection.insert(day.weekday)
            }
        } label: {
            Text(day.short)
                .font(FitFont.cardTitle)
                .foregroundStyle(
                    isSelected
                        ? FitColor.onAccent
                        : (isEnabled ? FitColor.textPrimary : FitColor.textSecondary)
                )
                .lineLimit(1)
                .minimumScaleFactor(0.8)
                .frame(maxWidth: .infinity, minHeight: cellSize)
                .background(isSelected ? FitColor.accent : FitColor.fill, in: Circle())
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(!isEnabled)
        .accessibilityLabel(day.long)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

private struct WeekdayPickerSample: View {
    @State private var three: Set<Int> = [2, 4, 6]
    @State private var some: Set<Int> = [3]

    var body: some View {
        FitScreen {
            FitCard { WeekdayPicker(selection: $three, maxCount: 3) }
            FitCard { WeekdayPicker(selection: $some, maxCount: 5) }
        }
    }
}

#Preview("Light") { WeekdayPickerSample() }
#Preview("Dark") { WeekdayPickerSample().preferredColorScheme(.dark) }
#Preview("A11y 3") { WeekdayPickerSample().dynamicTypeSize(.accessibility3) }

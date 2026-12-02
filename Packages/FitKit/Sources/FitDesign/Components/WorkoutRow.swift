// Mẫu: component — hàng buổi tập trong List của mẫu B (Lịch, Lịch sử buổi tập).
import SwiftUI

/// One session in a list: date, title, short detail and status chips.
/// Inside a `List` + `NavigationLink` the system draws the chevron.
public struct WorkoutRow: View {
    private let title: String
    private let dateText: String
    private let detail: String?
    private let chips: [FitChip.Kind]
    private let isToday: Bool
    @Environment(\.dynamicTypeSize) private var typeSize

    /// - Parameters:
    ///   - dateText: already formatted, e.g. `FitFormat.day(date)`.
    ///   - detail: e.g. the template focus, "Gập gối, đẩy ngang, kéo".
    ///   - chips: status first (Hoàn thành / Bỏ lỡ), then Deload / Test.
    ///   - isToday: shows "Hôm nay" in accent before the date.
    public init(
        title: String, dateText: String, detail: String? = nil, chips: [FitChip.Kind] = [],
        isToday: Bool = false
    ) {
        self.title = title
        self.dateText = dateText
        self.detail = detail
        self.chips = chips
        self.isToday = isToday
    }

    public var body: some View {
        let layout =
            typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: FitSpacing.s))
            : AnyLayout(HStackLayout(alignment: .center, spacing: FitSpacing.s))
        layout {
            VStack(alignment: .leading, spacing: FitSpacing.xs) {
                HStack(spacing: FitSpacing.xs) {
                    if isToday {
                        Text("Hôm nay").foregroundStyle(FitColor.accent).fontWeight(.semibold)
                        Text("·").foregroundStyle(FitColor.textSecondary)
                    }
                    Text(dateText).foregroundStyle(FitColor.textSecondary)
                }
                .font(FitFont.caption)
                Text(title)
                    .font(FitFont.body)
                    .foregroundStyle(FitColor.textPrimary)
                if let detail {
                    Text(detail)
                        .font(FitFont.caption)
                        .foregroundStyle(FitColor.textSecondary)
                }
            }
            if !typeSize.isAccessibilitySize { Spacer(minLength: 0) }
            if !chips.isEmpty {
                ViewThatFits(in: .horizontal) {
                    HStack(spacing: FitSpacing.xs) { chipViews }
                    VStack(alignment: .trailing, spacing: FitSpacing.xs) { chipViews }
                }
            }
        }
        .frame(minHeight: FitSize.minTapTarget)
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }

    private var chipViews: some View {
        ForEach(chips, id: \.self) { FitChip($0) }
    }
}

private struct WorkoutRowSample: View {
    var body: some View {
        NavigationStack {
            List {
                Section("Tuần 1 · Nền tảng") {
                    WorkoutRow(
                        title: "Toàn thân A", dateText: "T2, 7/12",
                        detail: "Gập gối, đẩy ngang, kéo", chips: [.missed])
                    WorkoutRow(
                        title: "Toàn thân B", dateText: "T4, 9/12",
                        detail: "Gập hông, đẩy lên, chùng chân", chips: [.completed])
                    WorkoutRow(
                        title: "Toàn thân C", dateText: "T6, 11/12",
                        detail: "Chân một bên, đẩy ngang, kéo", isToday: true)
                }
                Section("Tuần 4 · Nền tảng") {
                    WorkoutRow(title: "Toàn thân A", dateText: "T2, 28/12", chips: [.deload])
                    WorkoutRow(
                        title: "Kiểm tra thể lực", dateText: "T6, 1/1",
                        chips: [.deload, .fitnessTest])
                }
            }
            .navigationTitle("Lịch")
        }
    }
}

#Preview("Light") { WorkoutRowSample() }
#Preview("Dark") { WorkoutRowSample().preferredColorScheme(.dark) }
#Preview("A11y 3") { WorkoutRowSample().dynamicTypeSize(.accessibility3) }

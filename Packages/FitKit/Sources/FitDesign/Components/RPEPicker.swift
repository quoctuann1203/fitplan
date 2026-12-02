// Mẫu: component — chọn mức mệt sau hiệp/buổi trong mẫu E (Workout Player) và D.
import SwiftUI

/// Rate of perceived exertion 1–10, with a short description of the selected level.
public struct RPEPicker: View {
    @Binding private var selection: Int?
    @ScaledMetric(relativeTo: .body) private var cellSize: CGFloat = FitSize.minTapTarget

    public init(selection: Binding<Int?>) {
        self._selection = selection
    }

    /// Short Vietnamese description for an RPE level.
    public static func description(for level: Int) -> String {
        switch level {
        case ...2: "Rất nhẹ, như khởi động"
        case 3...4: "Nhẹ, thở bình thường"
        case 5...6: "Vừa, còn 4 rep trở lên"
        case 7: "Khá nặng, còn 3 rep"
        case 8: "Nặng, còn 2 rep"
        case 9: "Rất nặng, còn 1 rep"
        default: "Kiệt sức, không thêm được rep nào"
        }
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: FitSpacing.m) {
            LazyVGrid(
                columns: [GridItem(.adaptive(minimum: cellSize), spacing: FitSpacing.s)],
                spacing: FitSpacing.s
            ) {
                ForEach(1...10, id: \.self) { level in
                    levelButton(level)
                }
            }
            Text(
                selection.map { "\($0) · \(Self.description(for: $0))" }
                    ?? "Chọn mức mệt từ 1 đến 10"
            )
            .font(FitFont.body)
            .foregroundStyle(selection == nil ? FitColor.textSecondary : FitColor.textPrimary)
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityHidden(true)
        }
    }

    private func levelButton(_ level: Int) -> some View {
        let isSelected = selection == level
        let shape = RoundedRectangle(cornerRadius: FitRadius.control, style: .continuous)
        return Button {
            selection = level
        } label: {
            Text("\(level)")
                .font(FitFont.cardTitle.monospacedDigit())
                .foregroundStyle(isSelected ? FitColor.onAccent : FitColor.textPrimary)
                .frame(maxWidth: .infinity, minHeight: cellSize)
                .background(isSelected ? FitColor.accent : FitColor.fill, in: shape)
                .contentShape(shape)
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Mức \(level), \(Self.description(for: level))")
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

private struct RPEPickerSample: View {
    @State private var empty: Int? = nil
    @State private var selected: Int? = 7

    var body: some View {
        FitScreen {
            FitCard { RPEPicker(selection: $empty) }
            FitCard { RPEPicker(selection: $selected) }
        }
    }
}

#Preview("Light") { RPEPickerSample() }
#Preview("Dark") { RPEPickerSample().preferredColorScheme(.dark) }
#Preview("A11y 3") { RPEPickerSample().dynamicTypeSize(.accessibility3) }

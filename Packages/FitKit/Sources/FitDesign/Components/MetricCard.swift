// Mẫu: component — thẻ chỉ số trong mẫu A (Hôm nay, Tiến trình, Hồ sơ xuất phát).
import SwiftUI

/// Plain data for one metric tile.
public struct MetricItem: Identifiable, Sendable, Equatable {
    public var id: String { label }
    public var icon: String
    public var label: String
    /// Formatted number without unit ("69,0"); nil shows "—" (no data yet).
    public var value: String?
    public var unit: String?
    public var change: MetricChange?

    public init(
        icon: String, label: String, value: String?, unit: String? = nil,
        change: MetricChange? = nil
    ) {
        self.icon = icon
        self.label = label
        self.value = value
        self.unit = unit
        self.change = change
    }
}

/// Icon + label + big value + unit + change (▲/▼ with color).
public struct MetricCard: View {
    private let item: MetricItem

    public init(_ item: MetricItem) {
        self.item = item
    }

    public var body: some View {
        FitCard {
            Label(item.label, systemImage: item.icon)
                .font(FitFont.caption)
                .foregroundStyle(FitColor.textSecondary)
            HStack(alignment: .firstTextBaseline, spacing: FitSpacing.xs) {
                Text(item.value ?? "—")
                    .font(FitFont.metricValue)
                    .foregroundStyle(
                        item.value == nil ? FitColor.textSecondary : FitColor.textPrimary)
                if let unit = item.unit, item.value != nil {
                    Text(unit)
                        .font(FitFont.metricUnit)
                        .foregroundStyle(FitColor.textSecondary)
                }
            }
            if let change = item.change {
                ChangeLabel(change: change)
            } else if item.value == nil {
                Text("Chưa có số đo")
                    .font(FitFont.caption)
                    .foregroundStyle(FitColor.textSecondary)
            }
            Spacer(minLength: 0)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityText)
    }

    private var accessibilityText: String {
        guard let value = item.value else { return "\(item.label), chưa có số đo" }
        var text = "\(item.label), \(value)"
        if let unit = item.unit { text += " \(unit)" }
        if let change = item.change { text += ", \(change.accessibilityText)" }
        return text
    }
}

extension MetricItem {
    /// Reference user: 69 kg, waist 84 cm, body fat 18,1 %.
    static let samples: [MetricItem] = [
        MetricItem(
            icon: FitIcon.weight, label: "Cân nặng", value: FitFormat.weightValue(68.5), unit: "kg",
            change: .delta(-0.5, unit: "kg", lowerIsBetter: true)),
        MetricItem(
            icon: FitIcon.waist, label: "Vòng eo", value: FitFormat.lengthValue(83), unit: "cm",
            change: .delta(-1, unit: "cm", lowerIsBetter: true)),
        MetricItem(
            icon: FitIcon.bodyFat, label: "% mỡ", value: FitFormat.percentValue(18.6), unit: "%",
            change: .delta(0.5, unit: "%", lowerIsBetter: true)),
        MetricItem(icon: FitIcon.duration, label: "Thời lượng tập", value: nil, unit: "phút"),
    ]
}

private struct MetricCardSample: View {
    var body: some View {
        FitScreen {
            ForEach(MetricItem.samples) { MetricCard($0) }
        }
    }
}

#Preview("Light") { MetricCardSample() }
#Preview("Dark") { MetricCardSample().preferredColorScheme(.dark) }
#Preview("A11y 3") { MetricCardSample().dynamicTypeSize(.accessibility3) }

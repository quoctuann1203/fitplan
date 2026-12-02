// Mẫu: component — thẻ chỉ số trong mẫu A (Hôm nay, Tiến trình, Hồ sơ xuất phát).
import SwiftUI

/// A short line under a metric value, e.g. a BMI band or a health warning.
public struct MetricNote: Sendable, Equatable {
    public var text: String
    /// Warnings show an icon and the `warning` color; never color alone.
    public var isWarning: Bool

    public init(_ text: String, isWarning: Bool = false) {
        self.text = text
        self.isWarning = isWarning
    }
}

/// Plain data for one metric tile.
public struct MetricItem: Identifiable, Sendable, Equatable {
    public var id: String { label }
    public var icon: String
    public var label: String
    /// Formatted number without unit ("69,0"); nil shows "—" (no data yet).
    public var value: String?
    public var unit: String?
    public var change: MetricChange?
    public var note: MetricNote?

    public init(
        icon: String, label: String, value: String?, unit: String? = nil,
        change: MetricChange? = nil, note: MetricNote? = nil
    ) {
        self.icon = icon
        self.label = label
        self.value = value
        self.unit = unit
        self.change = change
        self.note = note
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
            }
            if let note = item.note {
                noteView(note)
            } else if item.value == nil, item.change == nil {
                Text("Chưa có số đo")
                    .font(FitFont.caption)
                    .foregroundStyle(FitColor.textSecondary)
            }
            Spacer(minLength: 0)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityText)
    }

    @ViewBuilder private func noteView(_ note: MetricNote) -> some View {
        if note.isWarning {
            Label(note.text, systemImage: FitIcon.error)
                .font(FitFont.caption)
                .foregroundStyle(FitColor.warning)
        } else {
            Text(note.text)
                .font(FitFont.caption)
                .foregroundStyle(FitColor.textSecondary)
        }
    }

    private var accessibilityText: String {
        guard let value = item.value else { return "\(item.label), chưa có số đo" }
        var text = "\(item.label), \(value)"
        if let unit = item.unit { text += " \(unit)" }
        if let change = item.change { text += ", \(change.accessibilityText)" }
        if let note = item.note {
            text += note.isWarning ? ", cảnh báo: \(note.text)" : ", \(note.text)"
        }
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
        MetricItem(
            icon: FitIcon.bmi, label: "BMI", value: FitFormat.number(24.4, fractionDigits: 1),
            note: MetricNote("Thừa cân (chuẩn châu Á)")),
        MetricItem(
            icon: FitIcon.waist, label: "Eo / chiều cao",
            value: FitFormat.number(0.5, fractionDigits: 2),
            note: MetricNote("Từ 0,5: nên giảm eo", isWarning: true)),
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

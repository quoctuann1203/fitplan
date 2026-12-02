// Mẫu: component — chỉ số kèm thang phân loại trong mẫu A (Hồ sơ xuất phát, Tiến trình).
import SwiftUI

/// One band of a `MetricGauge` scale, e.g. BMI 18,5–22,9 "Bình thường".
public struct GaugeZone: Sendable, Equatable {
    public enum Tone: Sendable { case good, caution, bad }

    /// The band runs from the previous zone's `upperBound` (or the scale start) up to this.
    public var upperBound: Double
    public var title: String
    public var tone: Tone

    public init(upTo upperBound: Double, _ title: String, tone: Tone) {
        self.upperBound = upperBound
        self.title = title
        self.tone = tone
    }

    var color: Color {
        switch tone {
        case .good: FitColor.positive
        case .caution: FitColor.warning
        case .bad: FitColor.negative
        }
    }

    var icon: String {
        switch tone {
        case .good: FitIcon.completed
        case .caution, .bad: FitIcon.error
        }
    }
}

/// A metric shown as a marker on a coloured scale, so the number explains itself:
/// label, big value, the band it falls in (icon + text, never colour alone) and a linear gauge.
public struct MetricGauge: View {
    private let icon: String
    private let label: String
    private let value: Double
    private let valueText: String
    private let unit: String?
    private let range: ClosedRange<Double>
    private let zones: [GaugeZone]
    private let rangeLabels: (String, String)
    private let footnote: String?

    /// - Parameters:
    ///   - valueText: formatted with `FitFormat` ("24,4").
    ///   - range: the visible scale; values outside sit at the ends.
    ///   - zones: ascending by `upperBound`; the last one should reach `range.upperBound`.
    ///   - rangeLabels: formatted scale ends ("15", "32").
    public init(
        icon: String, label: String, value: Double, valueText: String, unit: String? = nil,
        range: ClosedRange<Double>, zones: [GaugeZone], rangeLabels: (String, String),
        footnote: String? = nil
    ) {
        self.icon = icon
        self.label = label
        self.value = value
        self.valueText = valueText
        self.unit = unit
        self.range = range
        self.zones = zones
        self.rangeLabels = rangeLabels
        self.footnote = footnote
    }

    private var zone: GaugeZone? {
        zones.first { value < $0.upperBound } ?? zones.last
    }

    public var body: some View {
        FitCard {
            Label(label, systemImage: icon)
                .font(FitFont.caption)
                .foregroundStyle(FitColor.textSecondary)

            ViewThatFits(in: .horizontal) {
                HStack(alignment: .firstTextBaseline) {
                    valueView
                    Spacer(minLength: FitSpacing.s)
                    zoneBadge
                }
                VStack(alignment: .leading, spacing: FitSpacing.xs) {
                    valueView
                    zoneBadge
                }
            }

            Gauge(value: min(max(value, range.lowerBound), range.upperBound), in: range) {
                EmptyView()
            } currentValueLabel: {
                EmptyView()
            } minimumValueLabel: {
                Text(rangeLabels.0)
            } maximumValueLabel: {
                Text(rangeLabels.1)
            }
            .gaugeStyle(.accessoryLinear)
            .tint(gradient)
            .font(FitFont.caption)
            .foregroundStyle(FitColor.textSecondary)

            if let footnote {
                Text(footnote)
                    .font(FitFont.caption)
                    .foregroundStyle(FitColor.textSecondary)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityText)
    }

    private var valueView: some View {
        HStack(alignment: .firstTextBaseline, spacing: FitSpacing.xs) {
            Text(valueText)
                .font(FitFont.metricValue)
                .foregroundStyle(FitColor.textPrimary)
            if let unit {
                Text(unit)
                    .font(FitFont.metricUnit)
                    .foregroundStyle(FitColor.textSecondary)
            }
        }
    }

    @ViewBuilder private var zoneBadge: some View {
        if let zone {
            Label(zone.title, systemImage: zone.icon)
                .font(FitFont.caption.weight(.semibold))
                .foregroundStyle(zone.color)
                .padding(.horizontal, FitSpacing.s)
                .padding(.vertical, FitSpacing.xs)
                .background(zone.color.opacity(0.12), in: Capsule())
        }
    }

    /// Hard-edged bands: each zone colour holds from its start to its end.
    private var gradient: Gradient {
        let span = range.upperBound - range.lowerBound
        guard span > 0, !zones.isEmpty else { return Gradient(colors: [FitColor.accent]) }
        var stops: [Gradient.Stop] = []
        var start = range.lowerBound
        for zone in zones {
            let end = min(zone.upperBound, range.upperBound)
            guard end > start else { continue }
            stops.append(.init(color: zone.color, location: (start - range.lowerBound) / span))
            stops.append(.init(color: zone.color, location: (end - range.lowerBound) / span))
            start = end
        }
        return Gradient(stops: stops)
    }

    private var accessibilityText: String {
        var text = "\(label), \(valueText)"
        if let unit { text += " \(unit)" }
        if let zone { text += ", \(zone.title)" }
        if let footnote { text += ". \(footnote)" }
        return text
    }
}

extension GaugeZone {
    /// BMI, Asian cut-offs (docs: CLAUDE.md "Công thức").
    static let bmiAsianSample: [GaugeZone] = [
        GaugeZone(upTo: 18.5, "Thiếu cân", tone: .caution),
        GaugeZone(upTo: 23, "Bình thường", tone: .good),
        GaugeZone(upTo: 25, "Thừa cân", tone: .caution),
        GaugeZone(upTo: 40, "Béo phì", tone: .bad),
    ]
}

private struct MetricGaugeSample: View {
    var body: some View {
        FitScreen {
            MetricGauge(
                icon: FitIcon.bmi, label: "BMI", value: 24.4,
                valueText: FitFormat.number(24.4, fractionDigits: 1), range: 15...32,
                zones: GaugeZone.bmiAsianSample, rangeLabels: ("15", "32"),
                footnote: "Chuẩn châu Á")
            MetricGauge(
                icon: FitIcon.waist, label: "Eo / chiều cao", value: 0.45,
                valueText: FitFormat.number(0.45, fractionDigits: 2), range: 0.35...0.7,
                zones: [
                    GaugeZone(upTo: 0.5, "Tốt", tone: .good),
                    GaugeZone(upTo: 0.6, "Nên giảm eo", tone: .caution),
                    GaugeZone(upTo: 1, "Cao", tone: .bad),
                ], rangeLabels: ("0,35", "0,7"))
        }
    }
}

#Preview("Light") { MetricGaugeSample() }
#Preview("Dark") { MetricGaugeSample().preferredColorScheme(.dark) }
#Preview("A11y 3") { MetricGaugeSample().dynamicTypeSize(.accessibility3) }

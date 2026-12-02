// Mẫu: component — thẻ biểu đồ trong mẫu A (Tiến trình, Kết quả).
import Charts
import SwiftUI

/// One dated reading.
public struct ChartPoint: Identifiable, Sendable, Equatable {
    public var id: Date { date }
    public var date: Date
    public var value: Double

    public init(date: Date, value: Double) {
        self.date = date
        self.value = value
    }
}

/// A line on a `FitChartCard`. The kind fixes the color token.
public struct ChartSeries: Identifiable, Sendable, Equatable {
    public enum Kind: Sendable {
        case waist, weight, bodyFat

        var color: Color {
            switch self {
            case .waist: FitColor.chartWaist
            case .weight: FitColor.chartWeight
            case .bodyFat: FitColor.chartBodyFat
            }
        }

        var defaultName: String {
            switch self {
            case .waist: "Vòng eo"
            case .weight: "Cân nặng"
            case .bodyFat: "% mỡ"
            }
        }
    }

    public var id: String { name }
    public var kind: Kind
    public var name: String
    public var points: [ChartPoint]

    public init(_ kind: Kind, name: String? = nil, points: [ChartPoint]) {
        self.kind = kind
        self.name = name ?? kind.defaultName
        self.points = points
    }
}

/// `FitCard` with a Swift Charts line chart: date axis, value axis, legend for 2+ series,
/// series colors from chart tokens, and a spoken summary for VoiceOver.
public struct FitChartCard: View {
    private let title: String
    private let subtitle: String?
    private let series: [ChartSeries]
    private let unit: String
    private let summary: String
    @ScaledMetric(relativeTo: .body) private var chartHeight: CGFloat = 200

    /// - Parameters:
    ///   - unit: value unit, used for the axis title in VoiceOver ("cm").
    ///   - summary: trend in words, read by VoiceOver ("Vòng eo giảm 3 cm sau 4 tuần").
    public init(
        _ title: String, subtitle: String? = nil, series: [ChartSeries], unit: String,
        summary: String
    ) {
        self.title = title
        self.subtitle = subtitle
        self.series = series
        self.unit = unit
        self.summary = summary
    }

    private var isEmpty: Bool { series.allSatisfy(\.points.isEmpty) }

    public var body: some View {
        FitCard {
            VStack(alignment: .leading, spacing: FitSpacing.xs) {
                Text(title)
                    .font(FitFont.cardTitle)
                    .foregroundStyle(FitColor.textPrimary)
                if let subtitle {
                    Text(subtitle)
                        .font(FitFont.caption)
                        .foregroundStyle(FitColor.textSecondary)
                }
            }
            if isEmpty {
                VStack(spacing: FitSpacing.s) {
                    Image(systemName: FitIcon.progress).font(FitFont.sectionTitle)
                    Text("Chưa có dữ liệu. Biểu đồ hiện sau lần đo đầu tiên.")
                        .font(FitFont.caption)
                        .multilineTextAlignment(.center)
                }
                .foregroundStyle(FitColor.textSecondary)
                .frame(maxWidth: .infinity, minHeight: chartHeight / 2)
            } else {
                chart.frame(height: chartHeight)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(title)
        .accessibilityValue(isEmpty ? "Chưa có dữ liệu" : summary)
    }

    private var chart: some View {
        Chart {
            ForEach(series) { line in
                ForEach(line.points) { point in
                    LineMark(
                        x: .value("Ngày", point.date), y: .value(unit, point.value),
                        series: .value("Chỉ số", line.name)
                    )
                    .foregroundStyle(by: .value("Chỉ số", line.name))
                    .interpolationMethod(.monotone)
                    PointMark(x: .value("Ngày", point.date), y: .value(unit, point.value))
                        .foregroundStyle(by: .value("Chỉ số", line.name))
                        .symbolSize(30)
                }
            }
        }
        .chartForegroundStyleScale(domain: series.map(\.name), range: series.map(\.kind.color))
        .chartLegend(series.count > 1 ? .visible : .hidden)
        .chartLegend(position: .bottom, alignment: .leading)
        .chartYScale(domain: .automatic(includesZero: false))
        .chartXAxis {
            AxisMarks(values: .automatic(desiredCount: 4)) { value in
                AxisGridLine()
                AxisValueLabel {
                    if let date = value.as(Date.self) {
                        Text(FitFormat.dayMonth(date)).font(FitFont.caption)
                    }
                }
            }
        }
        .chartYAxis {
            AxisMarks(position: .leading, values: .automatic(desiredCount: 4)) { value in
                AxisGridLine()
                AxisValueLabel {
                    if let number = value.as(Double.self) {
                        Text(FitFormat.number(number, maxFractionDigits: 1)).font(FitFont.caption)
                    }
                }
            }
        }
    }
}

extension ChartSeries {
    /// Four weekly readings starting 1 Dec 2025, for previews and the gallery.
    static func sample(_ kind: Kind, _ values: [Double]) -> ChartSeries {
        let start = Date(timeIntervalSince1970: 1_764_547_200)
        return ChartSeries(
            kind,
            points: values.enumerated().map {
                ChartPoint(
                    date: start.addingTimeInterval(Double($0.offset) * 7 * 86_400),
                    value: $0.element)
            })
    }
}

private struct FitChartCardSample: View {
    var body: some View {
        FitScreen {
            FitChartCard(
                "Vòng eo", subtitle: "4 tuần gần nhất",
                series: [.sample(.waist, [84, 83.5, 82.5, 82])],
                unit: "cm", summary: "Vòng eo giảm 2 cm sau 4 tuần")
            FitChartCard(
                "Cân nặng và % mỡ",
                series: [
                    .sample(.weight, [69, 68.6, 68.4, 68]),
                    .sample(.bodyFat, [18.1, 17.8, 17.5, 17.2]),
                ],
                unit: "", summary: "Cân nặng giảm 1 kg, % mỡ giảm 0,9")
            FitChartCard(
                "Vòng eo", series: [ChartSeries(.waist, points: [])], unit: "cm", summary: "")
        }
    }
}

#Preview("Light") { FitChartCardSample() }
#Preview("Dark") { FitChartCardSample().preferredColorScheme(.dark) }
#Preview("A11y 3") { FitChartCardSample().dynamicTypeSize(.accessibility3) }

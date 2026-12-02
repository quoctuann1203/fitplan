// Mẫu: A (Tab gốc dạng thẻ) bên trong cover — bước 4 Onboarding: Hồ sơ xuất phát.
// Thứ tự: mục tiêu 12 tuần (điều quan trọng nhất) → chỉ số trên thang → năng lượng → mục tiêu ăn.
import FitCore
import FitDesign
import SwiftUI

struct BaselineSummaryView: View {
    let report: BaselineReport
    let waistCm: Double

    @State private var appeared = false

    var body: some View {
        FitScreen {
            goalCard

            SectionHeader("Chỉ số hiện tại")
            bmiGauge
            waistToHeightGauge
            bodyFatGauge
            MetricGrid(energyMetrics)

            SectionHeader("Mục tiêu mỗi ngày")
            FitCard {
                targetRow(FitIcon.energy, "Calo", FitFormat.kcal(report.calorieTarget))
                Divider()
                targetRow(FitIcon.protein, "Đạm", FitFormat.grams(report.proteinTarget))
                Text(
                    "Ăn ít hơn mức tiêu hao 300–500\u{00A0}kcal; đạm 1,6–2,0\u{00A0}g mỗi kg cân nặng."
                )
                .font(FitFont.caption)
                .foregroundStyle(FitColor.textSecondary)
            }

            Label {
                Text("Các chỉ số là ước tính từ công thức, không thay cho chẩn đoán y tế.")
            } icon: {
                Image(systemName: FitIcon.info)
            }
            .font(FitFont.caption)
            .foregroundStyle(FitColor.textSecondary)
            .padding(.horizontal, FitSpacing.xs)
        }
        .onAppear { appeared = true }
    }

    // MARK: Goal

    private var goalCard: some View {
        FitCard {
            Label("Mục tiêu 12 tuần", systemImage: FitIcon.goal)
                .font(FitFont.cardTitle)
                .foregroundStyle(FitColor.accent)
                .symbolEffect(.bounce, value: appeared)

            ViewThatFits(in: .horizontal) {
                HStack(alignment: .firstTextBaseline, spacing: FitSpacing.s) { goalNumbers }
                VStack(alignment: .leading, spacing: FitSpacing.xs) { goalNumbers }
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(
                "Vòng eo từ \(FitFormat.length(waistCm)) xuống \(goalRangeText)")

            Text(
                "Vòng eo giảm 4–6\u{00A0}cm. Giữ hoặc tăng nhẹ cân nặng trong khi eo nhỏ lại là dấu hiệu tăng cơ, giảm mỡ."
            )
            .font(FitFont.caption)
            .foregroundStyle(FitColor.textSecondary)
        }
    }

    private var goalRangeText: String {
        "\(FitFormat.lengthValue(report.waistGoalCm.lowerBound))–\(FitFormat.length(report.waistGoalCm.upperBound))"
    }

    @ViewBuilder private var goalNumbers: some View {
        Text(FitFormat.length(waistCm))
            .font(FitFont.metricValue)
            .foregroundStyle(FitColor.textSecondary)
        Image(systemName: FitIcon.towards)
            .font(FitFont.cardTitle)
            .foregroundStyle(FitColor.textSecondary)
        // Large bold text: accent passes the 3:1 large-text contrast in both modes.
        Text(goalRangeText)
            .font(FitFont.metricHero)
            .foregroundStyle(FitColor.accent)
    }

    // MARK: Gauges

    private var bmiGauge: some View {
        let zones = BMICategoryAsian.allCases.map { category in
            GaugeZone(
                upTo: category.upperBound ?? .infinity, category.title,
                tone: category == .normal ? .good : (category == .obese ? .bad : .caution))
        }
        return MetricGauge(
            icon: FitIcon.bmi, label: "BMI", value: report.bmi,
            valueText: FitFormat.number(report.bmi, fractionDigits: 1), range: 15...32,
            zones: zones, rangeLabels: ("15", "32"), footnote: "Chuẩn châu Á")
    }

    private var waistToHeightGauge: some View {
        let warning = BaselineReport.waistToHeightWarning
        return MetricGauge(
            icon: FitIcon.waist, label: "Eo / chiều cao", value: report.waistToHeight,
            valueText: FitFormat.number(report.waistToHeight, fractionDigits: 2),
            range: 0.35...0.7,
            zones: [
                GaugeZone(upTo: warning, "Tốt", tone: .good),
                GaugeZone(upTo: 0.6, "Nên giảm eo", tone: .caution),
                GaugeZone(upTo: .infinity, "Cao", tone: .bad),
            ],
            rangeLabels: (
                FitFormat.number(0.35, fractionDigits: 2), FitFormat.number(0.7, fractionDigits: 1)
            ),
            footnote:
                "Dưới \(FitFormat.number(warning, fractionDigits: 1)) là tốt cho sức khoẻ tim mạch."
        )
    }

    /// Bands for men from the American Council on Exercise chart.
    private var bodyFatGauge: some View {
        MetricGauge(
            icon: FitIcon.bodyFat, label: "Tỉ lệ mỡ", value: report.bodyFatPercent,
            valueText: FitFormat.percentValue(report.bodyFatPercent), unit: "%", range: 5...35,
            zones: [
                GaugeZone(upTo: 14, "Săn chắc", tone: .good),
                GaugeZone(upTo: 18, "Cân đối", tone: .good),
                GaugeZone(upTo: 25, "Trung bình", tone: .caution),
                GaugeZone(upTo: .infinity, "Cao", tone: .bad),
            ],
            rangeLabels: ("5%", "35%"),
            footnote: "Ước tính theo US Navy; thang ACE cho nam.")
    }

    private var energyMetrics: [MetricItem] {
        [
            MetricItem(
                icon: FitIcon.energy, label: "BMR", value: FitFormat.kcalValue(report.bmr),
                unit: "kcal", note: MetricNote("Năng lượng khi nghỉ")),
            MetricItem(
                icon: FitIcon.energy, label: "TDEE", value: FitFormat.kcalValue(report.tdee),
                unit: "kcal", note: MetricNote("Tiêu hao mỗi ngày, vận động nhẹ")),
        ]
    }

    private func targetRow(_ icon: String, _ label: String, _ value: String) -> some View {
        ViewThatFits(in: .horizontal) {
            HStack {
                Label(label, systemImage: icon).font(FitFont.body)
                Spacer(minLength: FitSpacing.s)
                Text(value).font(FitFont.cardTitle.monospacedDigit())
            }
            VStack(alignment: .leading, spacing: FitSpacing.xs) {
                Label(label, systemImage: icon).font(FitFont.body)
                Text(value).font(FitFont.cardTitle.monospacedDigit())
            }
        }
        .foregroundStyle(FitColor.textPrimary)
        .frame(minHeight: FitSize.minTapTarget)
        .accessibilityElement(children: .combine)
    }
}

private struct BaselineSummarySample: View {
    var body: some View {
        let model = OnboardingModel.preview(step: .summary)
        if let report = model.report {
            BaselineSummaryView(report: report, waistCm: 84)
        }
    }
}

#Preview("Light") { BaselineSummarySample() }
#Preview("Dark") { BaselineSummarySample().preferredColorScheme(.dark) }
#Preview("A11y 3") { BaselineSummarySample().dynamicTypeSize(.accessibility3) }

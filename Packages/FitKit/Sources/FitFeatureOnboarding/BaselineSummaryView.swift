// Mẫu: A (Tab gốc dạng thẻ) bên trong cover — bước 4 Onboarding: Hồ sơ xuất phát.
import FitCore
import FitDesign
import SwiftUI

struct BaselineSummaryView: View {
    let report: BaselineReport
    let waistCm: Double

    var body: some View {
        FitScreen {
            SectionHeader("Chỉ số hiện tại")
            MetricGrid(metrics)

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

            SectionHeader("Mục tiêu 12 tuần")
            FitCard {
                Label("Vòng eo giảm 4–6 cm", systemImage: FitIcon.goal)
                    .font(FitFont.cardTitle)
                    .foregroundStyle(FitColor.textPrimary)
                Text(
                    "\(FitFormat.length(waistCm)) → \(FitFormat.lengthValue(report.waistGoalCm.lowerBound))–\(FitFormat.length(report.waistGoalCm.upperBound))"
                )
                .font(FitFont.metricValue)
                .foregroundStyle(FitColor.textPrimary)
                Text(
                    "Giữ hoặc tăng nhẹ cân nặng trong khi eo nhỏ lại là dấu hiệu tăng cơ, giảm mỡ."
                )
                .font(FitFont.caption)
                .foregroundStyle(FitColor.textSecondary)
            }

            FitCard {
                Label {
                    Text("Các chỉ số là ước tính từ công thức, không thay cho chẩn đoán y tế.")
                        .font(FitFont.caption)
                        .foregroundStyle(FitColor.textSecondary)
                } icon: {
                    Image(systemName: FitIcon.info).foregroundStyle(FitColor.textSecondary)
                }
            }
        }
    }

    private var metrics: [MetricItem] {
        [
            MetricItem(
                icon: FitIcon.bmi, label: "BMI",
                value: FitFormat.number(report.bmi, fractionDigits: 1),
                note: MetricNote("\(report.bmiCategory.title) (chuẩn châu Á)")),
            MetricItem(
                icon: FitIcon.waist, label: "Eo / chiều cao",
                value: FitFormat.number(report.waistToHeight, fractionDigits: 2),
                note: report.isWaistToHeightHigh
                    ? MetricNote("Từ 0,5: nên giảm eo", isWarning: true)
                    : MetricNote("Dưới 0,5: tốt")),
            MetricItem(
                icon: FitIcon.bodyFat, label: "Tỉ lệ mỡ",
                value: FitFormat.percentValue(report.bodyFatPercent),
                unit: "%", note: MetricNote("Ước tính theo US Navy")),
            MetricItem(
                icon: FitIcon.energy, label: "BMR", value: FitFormat.kcalValue(report.bmr),
                unit: "kcal",
                note: MetricNote("Năng lượng khi nghỉ")),
            MetricItem(
                icon: FitIcon.energy, label: "TDEE", value: FitFormat.kcalValue(report.tdee),
                unit: "kcal",
                note: MetricNote("Tiêu hao mỗi ngày, vận động nhẹ")),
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

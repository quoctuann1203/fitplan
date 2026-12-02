// Mẫu: E (Toàn màn hình tập trung) — bước 3 Onboarding: số đo đầu vào.
import FitDesign
import SwiftUI

struct MeasurementStepView: View {
    @Bindable var model: OnboardingModel

    var body: some View {
        Form {
            Section {
                MeasurementField(
                    "Cân nặng", value: $model.weightKg, unit: "kg", systemImage: FitIcon.weight,
                    errorMessage: model.weightError)
            } footer: {
                Text("Cân buổi sáng, sau khi đi vệ sinh và trước khi ăn.")
            }
            Section {
                MeasurementField(
                    "Vòng eo", value: $model.waistCm, unit: "cm", systemImage: FitIcon.waist,
                    errorMessage: model.waistError)
            } footer: {
                Text("Đo ngang rốn, đứng thẳng, thở ra nhẹ. Thước sát da, không siết.")
            }
            Section {
                MeasurementField(
                    "Vòng cổ", value: $model.neckCm, unit: "cm", systemImage: FitIcon.waist,
                    errorMessage: model.neckError)
            } footer: {
                Text("Đo ngay dưới yết hầu, thước hơi chếch xuống phía trước.")
            }
            if let issue = model.measurementIssue,
                model.weightKg != nil && model.waistCm != nil && model.neckCm != nil
            {
                Section {
                    Label(issue, systemImage: FitIcon.error)
                        .font(FitFont.body)
                        .foregroundStyle(FitColor.negative)
                }
            }
        }
        .scrollDismissesKeyboard(.interactively)
    }
}

@MainActor private func empty() -> OnboardingModel {
    let model = OnboardingModel.preview(step: .measurements)
    model.weightKg = nil
    model.waistCm = nil
    model.neckCm = nil
    return model
}

#Preview("Light · trống") { MeasurementStepView(model: empty()) }
#Preview("Dark · đã nhập") {
    MeasurementStepView(model: .preview(step: .measurements)).preferredColorScheme(.dark)
}
#Preview("A11y 3") {
    MeasurementStepView(model: .preview(step: .measurements)).dynamicTypeSize(.accessibility3)
}

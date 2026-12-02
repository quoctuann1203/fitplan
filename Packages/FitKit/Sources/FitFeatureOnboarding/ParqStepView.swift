// Mẫu: E (Toàn màn hình tập trung) — bước 2 Onboarding: 7 câu PAR-Q.
import FitDesign
import SwiftUI

struct ParqStepView: View {
    @Bindable var model: OnboardingModel

    var body: some View {
        Form {
            Section {
                Text(
                    "Trả lời 7 câu hỏi sức khoẻ trước khi tập. Câu trả lời chỉ lưu trên máy của bạn."
                )
                .font(FitFont.body)
                .foregroundStyle(FitColor.textPrimary)
            }

            ForEach(ParqQuestions.all.indices, id: \.self) { index in
                Section {
                    Text(ParqQuestions.all[index])
                        .font(FitFont.body)
                        .foregroundStyle(FitColor.textPrimary)
                    Picker("Câu \(index + 1)", selection: $model.parqAnswers[index]) {
                        Text("Không").tag(Bool?.some(false))
                        Text("Có").tag(Bool?.some(true))
                    }
                    .pickerStyle(.segmented)
                    .accessibilityLabel("Câu \(index + 1): \(ParqQuestions.all[index])")
                } header: {
                    Text("Câu \(index + 1)/\(ParqQuestions.all.count)")
                }
            }

            if model.parqNeedsDoctor {
                Section {
                    Label {
                        Text(
                            "Bạn nên hỏi ý kiến bác sĩ trước khi tập. Bạn vẫn có thể tiếp tục, nhưng hãy bắt đầu nhẹ và dừng lại nếu đau ngực, chóng mặt hoặc khó thở."
                        )
                        .font(FitFont.body)
                        .foregroundStyle(FitColor.textPrimary)
                    } icon: {
                        Image(systemName: FitIcon.health).foregroundStyle(FitColor.warning)
                    }
                }
            }
        }
    }
}

@MainActor private func answered(_ yes: Int) -> OnboardingModel {
    let model = OnboardingModel.preview(step: .parq)
    if yes >= 0 { model.parqAnswers[yes] = true }
    return model
}

#Preview("Light") { ParqStepView(model: answered(-1)) }
#Preview("Dark · có Có") { ParqStepView(model: answered(5)).preferredColorScheme(.dark) }
#Preview("A11y 3") { ParqStepView(model: answered(0)).dynamicTypeSize(.accessibility3) }

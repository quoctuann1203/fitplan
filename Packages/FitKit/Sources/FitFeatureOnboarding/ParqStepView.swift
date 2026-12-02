// Mẫu: E (Toàn màn hình tập trung) — bước 2 Onboarding: 7 câu PAR-Q.
// Trả lời xong một câu thì tự cuộn tới câu chưa trả lời tiếp theo.
import FitDesign
import SwiftUI

struct ParqStepView: View {
    @Bindable var model: OnboardingModel
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private static let warningID = "parq-warning"

    private var answeredCount: Int { ParqQuestions.all.count - model.unansweredParqCount }

    var body: some View {
        ScrollViewReader { proxy in
            Form {
                introSection
                ForEach(ParqQuestions.all.indices, id: \.self) { index in
                    question(index).id(index)
                }
                if model.parqNeedsDoctor {
                    warningSection.id(Self.warningID)
                }
            }
            .onChange(of: model.parqAnswers) { old, new in
                guard let target = scrollTarget(old: old, new: new) else { return }
                Task { @MainActor in
                    try? await Task.sleep(for: .milliseconds(250))  // Let the picker settle first.
                    withAnimation(reduceMotion ? nil : .snappy) {
                        proxy.scrollTo(target, anchor: .center)
                    }
                }
            }
        }
    }

    private var introSection: some View {
        let total = ParqQuestions.all.count
        return Section {
            Text("Trả lời 7 câu hỏi sức khoẻ trước khi tập. Câu trả lời chỉ lưu trên máy của bạn.")
                .font(FitFont.body)
                .foregroundStyle(FitColor.textPrimary)
            VStack(alignment: .leading, spacing: FitSpacing.xs) {
                ProgressView(value: Double(answeredCount), total: Double(total))
                    .tint(FitColor.accent)
                Text("Đã trả lời \(answeredCount)/\(total) câu")
                    .contentTransition(.numericText(value: Double(answeredCount)))
                    .font(FitFont.caption)
                    .foregroundStyle(FitColor.textSecondary)
            }
            .animation(.snappy, value: answeredCount)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Đã trả lời \(answeredCount) trên \(total) câu")
        }
    }

    private var warningSection: some View {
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

    /// After a question is answered for the first time: the next unanswered question below it,
    /// else the first unanswered one, else the doctor warning if any answer was "Có".
    private func scrollTarget(old: [Bool?], new: [Bool?]) -> AnyHashable? {
        guard let changed = new.indices.first(where: { old[$0] == nil && new[$0] != nil })
        else { return nil }
        if let next = new.indices.first(where: { $0 > changed && new[$0] == nil }) {
            return AnyHashable(next)
        }
        if let first = new.indices.first(where: { new[$0] == nil }) { return AnyHashable(first) }
        return model.parqNeedsDoctor ? AnyHashable(Self.warningID) : nil
    }

    private func question(_ index: Int) -> some View {
        let answer = model.parqAnswers[index]
        return Section {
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
            HStack(spacing: FitSpacing.xs) {
                Text("Câu \(index + 1)/\(ParqQuestions.all.count)")
                if answer != nil {
                    Image(systemName: FitIcon.completed)
                        .foregroundStyle(FitColor.accent)
                        .transition(.scale.combined(with: .opacity))
                        .accessibilityLabel("Đã trả lời")
                }
            }
            .animation(.snappy, value: answer)
        } footer: {
            if answer == true {
                Label("Nên hỏi ý kiến bác sĩ trước khi tập.", systemImage: FitIcon.health)
                    .foregroundStyle(FitColor.warning)
            }
        }
    }
}

@MainActor private func answered(_ yes: Int) -> OnboardingModel {
    let model = OnboardingModel.preview(step: .parq)
    if yes >= 0 { model.parqAnswers[yes] = true }
    return model
}

@MainActor private func unanswered() -> OnboardingModel {
    let model = OnboardingModel.preview(step: .parq)
    model.parqAnswers = Array(repeating: nil, count: ParqQuestions.all.count)
    model.parqAnswers[0] = false
    return model
}

#Preview("Light · đang trả lời") { ParqStepView(model: unanswered()) }
#Preview("Dark · có Có") { ParqStepView(model: answered(5)).preferredColorScheme(.dark) }
#Preview("A11y 3") { ParqStepView(model: answered(0)).dynamicTypeSize(.accessibility3) }

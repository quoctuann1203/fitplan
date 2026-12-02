// Mẫu: E (Toàn màn hình tập trung) — bước 1 Onboarding: Form hồ sơ và lịch tập.
import FitCore
import FitDesign
import SwiftUI

struct ProfileStepView: View {
    @Bindable var model: OnboardingModel
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        Form {
            Section("Thông tin cơ bản") {
                if typeSize.isAccessibilitySize {
                    // Label above the value so the year is never truncated.
                    VStack(alignment: .leading, spacing: FitSpacing.xs) {
                        Text("Năm sinh").font(FitFont.body)
                        birthYearPicker.labelsHidden()
                    }
                } else {
                    birthYearPicker
                }
                MeasurementField(
                    "Chiều cao", value: $model.heightCm, unit: "cm", fractionDigits: 0,
                    errorMessage: model.heightError)
            }

            Section {
                Picker(
                    "Số ngày mỗi tuần",
                    selection: Binding(
                        get: { model.daysPerWeek }, set: { model.setDaysPerWeek($0) })
                ) {
                    ForEach(TrainingPreferences.allowedDaysPerWeek, id: \.self) { days in
                        Text("\(days) ngày").tag(days)
                    }
                }
                .pickerStyle(.segmented)
                WeekdayPicker(selection: $model.weekdays, maxCount: model.daysPerWeek)
                    .padding(.vertical, FitSpacing.xs)
            } header: {
                Text("Lịch tập")
            } footer: {
                Text("Nên có ít nhất một ngày nghỉ giữa hai buổi.")
            }

            Section("Mỗi buổi") {
                Picker("Thời lượng", selection: $model.sessionMinutes) {
                    ForEach(TrainingPreferences.allowedSessionMinutes, id: \.self) { minutes in
                        Text(FitFormat.minutes(minutes)).tag(minutes)
                    }
                }
                .pickerStyle(.segmented)
                DatePicker(
                    "Giờ nhắc tập", selection: $model.reminderTime, in: model.reminderRange,
                    displayedComponents: .hourAndMinute
                )
                .font(FitFont.body)
                .environment(\.locale, FitFormat.locale)
            }

            Section {
                ForEach(Equipment.allCases, id: \.self) { item in
                    Toggle(item.title, isOn: equipmentBinding(item))
                        .font(FitFont.body)
                        .tint(FitColor.accent)
                }
            } header: {
                Text("Dụng cụ có sẵn")
            } footer: {
                Text("Không có dụng cụ vẫn tập được với trọng lượng cơ thể.")
            }

            if let issue = model.profileIssue {
                Section {
                    Label(issue, systemImage: FitIcon.info)
                        .font(FitFont.body)
                        .foregroundStyle(FitColor.textSecondary)
                }
            }
        }
        .scrollDismissesKeyboard(.interactively)
    }

    private var birthYearPicker: some View {
        Picker("Năm sinh", selection: $model.birthYear) {
            ForEach(model.birthYears, id: \.self) { year in
                Text(verbatim: String(year)).tag(year)
            }
        }
        .font(FitFont.body)
    }

    private func equipmentBinding(_ item: Equipment) -> Binding<Bool> {
        Binding(
            get: { model.equipment.contains(item) },
            set: { isOn in
                if isOn { model.equipment.insert(item) } else { model.equipment.remove(item) }
            })
    }
}

#Preview("Light") { ProfileStepView(model: .preview(step: .profile)) }
#Preview("Dark") { ProfileStepView(model: .preview(step: .profile)).preferredColorScheme(.dark) }
#Preview("A11y 3") {
    ProfileStepView(model: .preview(step: .profile)).dynamicTypeSize(.accessibility3)
}

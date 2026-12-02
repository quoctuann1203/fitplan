import FitCore
import FitData
import FitDesign
import Foundation
import Observation
import SwiftData

/// State, validation and saving for the four onboarding steps.
@MainActor
@Observable
final class OnboardingModel {
    enum Step: Int, CaseIterable {
        case profile = 1
        case parq, measurements, summary

        var title: String {
            switch self {
            case .profile: "Hồ sơ"
            case .parq: "Sức khoẻ"
            case .measurements: "Số đo"
            case .summary: "Hồ sơ xuất phát"
            }
        }
    }

    // Valid input ranges. Outside these the value is almost certainly mistyped.
    static let heightRange: ClosedRange<Double> = 120...220
    static let weightRange: ClosedRange<Double> = 30...250
    static let waistRange: ClosedRange<Double> = 50...200
    static let neckRange: ClosedRange<Double> = 20...70
    static let minAge = 15
    static let maxAge = 100

    var step: Step = .profile

    // Step 1
    var birthYear: Int
    var heightCm: Double?
    private(set) var daysPerWeek = TrainingPreferences.defaults.daysPerWeek
    var weekdays = TrainingPreferences.defaults.weekdays
    var sessionMinutes = TrainingPreferences.defaults.sessionMinutes
    var reminderTime: Date
    var equipment = TrainingPreferences.defaults.equipment

    // Step 2: nil = not answered yet.
    var parqAnswers: [Bool?] = Array(repeating: nil, count: ProfileInput.parqQuestionCount)

    // Step 3
    var weightKg: Double?
    var waistCm: Double?
    var neckCm: Double?

    let now: Date
    let calendar: Calendar

    init(now: Date = .now, calendar: Calendar = .current) {
        self.now = now
        self.calendar = calendar
        let year = calendar.component(.year, from: now)
        birthYear = year - 25
        let defaults = TrainingPreferences.defaults
        reminderTime =
            calendar.date(
                bySettingHour: defaults.reminderHour, minute: defaults.reminderMinute, second: 0,
                of: now) ?? now
    }

    // MARK: Step 1

    var birthYears: [Int] {
        let year = calendar.component(.year, from: now)
        return Array(((year - Self.maxAge)...(year - Self.minAge)).reversed())
    }

    /// Changing the number of days resets the picked weekdays to a spread-out default.
    func setDaysPerWeek(_ days: Int) {
        guard days != daysPerWeek else { return }
        daysPerWeek = days
        weekdays = TrainingPreferences.defaultWeekdays(for: days)
    }

    /// Reminder can be set between 7:00 and 22:00.
    var reminderRange: ClosedRange<Date> {
        let start = calendar.date(bySettingHour: 7, minute: 0, second: 0, of: now) ?? now
        let end = calendar.date(bySettingHour: 22, minute: 0, second: 0, of: now) ?? now
        return start...end
    }

    var preferences: TrainingPreferences {
        let time = calendar.dateComponents([.hour, .minute], from: reminderTime)
        return TrainingPreferences(
            daysPerWeek: daysPerWeek, weekdays: weekdays, sessionMinutes: sessionMinutes,
            reminderHour: time.hour ?? 18, reminderMinute: time.minute ?? 30, equipment: equipment)
    }

    var heightError: String? {
        rangeError(heightCm, Self.heightRange, "Chiều cao", unit: "cm")
    }

    /// Why "Tiếp tục" is disabled on step 1, or nil when the step is complete.
    var profileIssue: String? {
        if heightCm == nil { return "Nhập chiều cao để tiếp tục." }
        if heightError != nil { return "Kiểm tra lại chiều cao." }
        if weekdays.count != daysPerWeek { return "Chọn đủ \(daysPerWeek) ngày tập." }
        if (try? preferences.validate()) == nil { return "Kiểm tra lại lịch tập." }
        return nil
    }

    // MARK: Step 2

    var unansweredParqCount: Int { parqAnswers.filter { $0 == nil }.count }
    var parqNeedsDoctor: Bool { parqAnswers.contains(true) }

    // MARK: Step 3

    var weightError: String? { rangeError(weightKg, Self.weightRange, "Cân nặng", unit: "kg") }
    var waistError: String? { rangeError(waistCm, Self.waistRange, "Vòng eo", unit: "cm") }
    var neckError: String? {
        if let neckCm, let waistCm, neckCm >= waistCm { return "Vòng cổ phải nhỏ hơn vòng eo." }
        return rangeError(neckCm, Self.neckRange, "Vòng cổ", unit: "cm")
    }

    var metrics: BodyMetrics? {
        guard let heightCm, let weightKg, let waistCm, let neckCm else { return nil }
        return BodyMetrics(
            sex: .male, ageYears: age(birthYear: birthYear, at: now, calendar: calendar),
            weightKg: weightKg, heightCm: heightCm, waistCm: waistCm, neckCm: neckCm)
    }

    var report: BaselineReport? {
        guard let metrics else { return nil }
        return try? BaselineReport(metrics: metrics)
    }

    /// Why "Tiếp tục" is disabled on step 3, or nil when the step is complete.
    var measurementIssue: String? {
        if weightKg == nil || waistCm == nil || neckCm == nil {
            return "Nhập đủ cân nặng, vòng eo và vòng cổ."
        }
        if weightError != nil || waistError != nil || neckError != nil {
            return "Kiểm tra lại các số đo."
        }
        if report == nil { return "Số đo chưa hợp lý. Kiểm tra lại vòng eo và vòng cổ." }
        return nil
    }

    // MARK: Navigation

    var canContinue: Bool {
        switch step {
        case .profile: profileIssue == nil
        case .parq: unansweredParqCount == 0
        case .measurements: measurementIssue == nil
        case .summary: report != nil
        }
    }

    func next() {
        guard canContinue, let following = Step(rawValue: step.rawValue + 1) else { return }
        step = following
    }

    func back() {
        guard let previous = Step(rawValue: step.rawValue - 1) else { return }
        step = previous
    }

    // MARK: Saving

    /// Saves the profile and the baseline measurement. The program starts today.
    func finish(context: ModelContext) throws {
        guard let heightCm, let weightKg, let waistCm, let neckCm else { return }
        let input = ProfileInput(
            sex: .male, birthYear: birthYear, heightCm: heightCm, preferences: preferences,
            parqAnswers: parqAnswers.map { $0 ?? false })
        let profile = try ProfileRepository(context: context).save(
            input, programStartDate: calendar.startOfDay(for: now), now: now, calendar: calendar)
        try MeasurementRepository(context: context).addMeasurement(
            kind: .baseline, date: now, weightKg: weightKg, waistCm: waistCm, neckCm: neckCm,
            profile: profile)
    }

    private func rangeError(
        _ value: Double?, _ range: ClosedRange<Double>, _ name: String, unit: String
    ) -> String? {
        guard let value, !range.contains(value) else { return nil }
        let low = FitFormat.number(range.lowerBound, maxFractionDigits: 0)
        let high = FitFormat.number(range.upperBound, maxFractionDigits: 0)
        return "\(name) phải từ \(low) đến \(high) \(unit)."
    }
}

extension OnboardingModel {
    /// Filled with the reference user (168 cm, 69 kg, waist 84, neck 37) for previews.
    static func preview(step: Step) -> OnboardingModel {
        let model = OnboardingModel()
        model.birthYear = 2000
        model.heightCm = 168
        model.parqAnswers = Array(repeating: false, count: ProfileInput.parqQuestionCount)
        model.weightKg = 69
        model.waistCm = 84
        model.neckCm = 37
        model.step = step
        return model
    }
}

extension Equipment {
    var title: String {
        switch self {
        case .mat: "Thảm tập"
        case .resistanceBand: "Dây kháng lực"
        case .dumbbell: "Tạ đơn"
        case .pullUpBar: "Xà đơn"
        }
    }
}

extension BMICategoryAsian {
    var title: String {
        switch self {
        case .underweight: "Thiếu cân"
        case .normal: "Bình thường"
        case .overweight: "Thừa cân"
        case .obese: "Béo phì"
        }
    }
}

/// PAR-Q general health questions (adapted from PAR-Q+).
enum ParqQuestions {
    static let all = [
        "Bác sĩ đã từng nói bạn có bệnh tim hoặc huyết áp cao?",
        "Bạn có bị đau ngực khi nghỉ ngơi, khi sinh hoạt hằng ngày hoặc khi vận động?",
        "Trong 12 tháng qua, bạn có bị mất thăng bằng vì chóng mặt, hoặc bị ngất?",
        "Bạn có đang mắc bệnh mạn tính nào khác (ngoài tim và huyết áp)?",
        "Bạn có đang dùng thuốc kê đơn cho một bệnh mạn tính?",
        "Bạn có vấn đề về xương, khớp, cơ, gân hoặc dây chằng có thể nặng hơn khi vận động?",
        "Bác sĩ có từng nói bạn chỉ nên vận động khi có nhân viên y tế giám sát?",
    ]
}

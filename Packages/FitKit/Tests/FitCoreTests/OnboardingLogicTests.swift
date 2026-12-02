import Foundation
import Testing

@testable import FitCore

@Suite("TrainingPreferences")
struct TrainingPreferencesTests {
    @Test func defaultsAreValid() throws {
        try TrainingPreferences.defaults.validate()
    }

    @Test(arguments: [3, 4, 5])
    func defaultWeekdaysMatchCount(days: Int) throws {
        var prefs = TrainingPreferences.defaults
        prefs.daysPerWeek = days
        prefs.weekdays = TrainingPreferences.defaultWeekdays(for: days)
        try prefs.validate()
        #expect(!prefs.weekdays.contains(1))  // never Sunday by default
    }

    @Test func weekdayCountMustMatchDays() {
        var prefs = TrainingPreferences.defaults
        prefs.daysPerWeek = 4
        #expect(throws: FormulaError.outOfRange(field: "weekdays")) { try prefs.validate() }
    }

    @Test(arguments: [2, 6])
    func rejectsDaysPerWeek(days: Int) {
        var prefs = TrainingPreferences.defaults
        prefs.daysPerWeek = days
        #expect(throws: FormulaError.outOfRange(field: "daysPerWeek")) { try prefs.validate() }
    }

    @Test func rejectsSessionLength() {
        var prefs = TrainingPreferences.defaults
        prefs.sessionMinutes = 50
        #expect(throws: FormulaError.outOfRange(field: "sessionMinutes")) { try prefs.validate() }
    }

    @Test(arguments: [(6, 59), (22, 1), (23, 0)])
    func reminderOutsideQuietHoursRejected(hour: Int, minute: Int) {
        var prefs = TrainingPreferences.defaults
        prefs.reminderHour = hour
        prefs.reminderMinute = minute
        #expect(throws: FormulaError.outOfRange(field: "reminderTime")) { try prefs.validate() }
    }

    @Test(arguments: [(7, 0), (22, 0)])
    func reminderEdgesAllowed(hour: Int, minute: Int) throws {
        var prefs = TrainingPreferences.defaults
        prefs.reminderHour = hour
        prefs.reminderMinute = minute
        try prefs.validate()
    }

    @Test func ageFromBirthYear() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try #require(TimeZone(identifier: "Asia/Ho_Chi_Minh"))
        let date = try #require(calendar.date(from: DateComponents(year: 2026, month: 12, day: 2)))
        #expect(age(birthYear: 2000, at: date, calendar: calendar) == 26)
    }
}

@Suite("BaselineReport")
struct BaselineReportTests {
    @Test func referenceUser() throws {
        let report = try BaselineReport(
            metrics: BodyMetrics(
                sex: .male, ageYears: 26, weightKg: 69, heightCm: 168, waistCm: 84, neckCm: 37))
        #expect(abs(report.bmi - 24.4) <= 0.05)
        #expect(report.bmiCategory == .overweight)
        #expect(report.waistToHeight == 0.5)
        #expect(report.isWaistToHeightHigh)
        #expect(abs(report.bodyFatPercent - 18.1) <= 0.05)
        #expect(report.bmr == 1615)
        #expect(abs(report.tdee - 2220.625) < 1e-9)
        #expect(abs(report.calorieTarget.lowerBound - 1720.625) < 1e-9)
        #expect(abs(report.proteinTarget.upperBound - 138) < 1e-9)
        #expect(report.waistGoalCm == 78...80)
    }

    @Test func propagatesInvalidInput() {
        #expect(throws: FormulaError.inconsistentCircumferences) {
            try BaselineReport(
                metrics: BodyMetrics(
                    sex: .male, ageYears: 26, weightKg: 69, heightCm: 168, waistCm: 30, neckCm: 37))
        }
    }
}

import Foundation

/// Home equipment the user owns. Display names live in the UI layer.
public enum Equipment: String, Sendable, Codable, CaseIterable {
    case mat
    case resistanceBand
    case dumbbell
    case pullUpBar
}

/// How the user wants to train, collected during onboarding.
public struct TrainingPreferences: Sendable, Equatable, Codable {
    public static let allowedDaysPerWeek = [3, 4, 5]
    public static let allowedSessionMinutes = [30, 45, 60]

    public var daysPerWeek: Int
    /// `Calendar` weekday numbers: 1 = Sunday, 2 = Monday … 7 = Saturday.
    public var weekdays: Set<Int>
    public var sessionMinutes: Int
    public var reminderHour: Int
    public var reminderMinute: Int
    public var equipment: Set<Equipment>

    public init(
        daysPerWeek: Int, weekdays: Set<Int>, sessionMinutes: Int, reminderHour: Int,
        reminderMinute: Int, equipment: Set<Equipment>
    ) {
        self.daysPerWeek = daysPerWeek
        self.weekdays = weekdays
        self.sessionMinutes = sessionMinutes
        self.reminderHour = reminderHour
        self.reminderMinute = reminderMinute
        self.equipment = equipment
    }

    /// Spread-out default days: 3 → Mon/Wed/Fri, 4 → Mon/Tue/Thu/Fri, 5 → Mon–Fri.
    public static func defaultWeekdays(for daysPerWeek: Int) -> Set<Int> {
        switch daysPerWeek {
        case 3: [2, 4, 6]
        case 4: [2, 3, 5, 6]
        default: [2, 3, 4, 5, 6]
        }
    }

    /// Defaults for a new user: 3 days, 45 minutes, reminder 18:30, mat only.
    public static let defaults = TrainingPreferences(
        daysPerWeek: 3, weekdays: defaultWeekdays(for: 3), sessionMinutes: 45, reminderHour: 18,
        reminderMinute: 30, equipment: [.mat])

    /// Throws `FormulaError.outOfRange` naming the first invalid field.
    public func validate() throws(FormulaError) {
        guard Self.allowedDaysPerWeek.contains(daysPerWeek) else {
            throw .outOfRange(field: "daysPerWeek")
        }
        guard weekdays.count == daysPerWeek, weekdays.allSatisfy({ (1...7).contains($0) }) else {
            throw .outOfRange(field: "weekdays")
        }
        guard Self.allowedSessionMinutes.contains(sessionMinutes) else {
            throw .outOfRange(field: "sessionMinutes")
        }
        // Reminders are never scheduled before 7:00 or after 22:00.
        let minutes = reminderHour * 60 + reminderMinute
        guard (0...59).contains(reminderMinute), (7 * 60...22 * 60).contains(minutes) else {
            throw .outOfRange(field: "reminderTime")
        }
    }
}

/// Age in whole years from a birth year, as of `date` in `calendar`.
/// Birth year only (no birthday), so this can be one year high before the birthday.
public func age(birthYear: Int, at date: Date, calendar: Calendar) -> Int {
    calendar.component(.year, from: date) - birthYear
}

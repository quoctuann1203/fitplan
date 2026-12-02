import FitCore
import Foundation
import SwiftData

/// How a session reads on screen on a given day.
public enum WorkoutProgress: Sendable, Equatable {
    case completed
    /// Skipped, or still planned on a day that has passed.
    case missed
    /// Today or later, not done yet.
    case planned
}

extension ScheduledWorkout {
    public func progress(today: Date, calendar: Calendar) -> WorkoutProgress {
        switch status {
        case .completed: return .completed
        case .skipped: return .missed
        case .planned: return date < calendar.startOfDay(for: today) ? .missed : .planned
        }
    }
}

extension Enrollment {
    /// Last program week that has a session.
    public var lastWeek: Int { workouts.map(\.week).max() ?? 1 }

    /// Program week containing `day` (week N = the 7 days from `startDate + 7·(N−1)`),
    /// clamped to `1...lastWeek` so days before the start or after the end still map to a week.
    public func week(containing day: Date, calendar: Calendar) -> Int {
        let days =
            calendar.dateComponents(
                [.day], from: startDate, to: calendar.startOfDay(for: day)
            ).day ?? 0
        let week = days < 0 ? 1 : days / 7 + 1
        return min(max(week, 1), lastWeek)
    }

    /// Sessions of program week `week`, in date order.
    public func workouts(inWeek week: Int) -> [ScheduledWorkout] {
        sortedWorkouts.filter { $0.week == week }
    }
}

extension EnrollmentRepository {
    /// Makes sure a profile that has never had an enrollment gets one: lays out `program` from
    /// the profile's start date with its preferences. Returns the active enrollment, or nil if
    /// the user already finished or abandoned one (starting again is their choice).
    @discardableResult
    public func ensureEnrollment(
        program: ProgramDefinition, profile: UserProfile, now: Date, calendar: Calendar
    ) throws -> Enrollment? {
        if let running = try active() { return running }
        guard try context.fetchCount(FetchDescriptor<Enrollment>()) == 0 else { return nil }
        return try enroll(
            program: program, preferences: profile.preferences,
            startDate: profile.programStartDate, now: now, calendar: calendar)
    }
}

/// One calendar day of the program, numbered from 1 (the start date), for the Day 1…84 grid.
public struct ProgramDay: Identifiable {
    /// 1-based day number.
    public let number: Int
    /// Start of the day.
    public let date: Date
    /// Program week (day 1–7 = week 1).
    public let week: Int
    /// The session on this day, or nil for a rest day.
    public let workout: ScheduledWorkout?

    public var id: Int { number }
}

extension Enrollment {
    /// Number of days the grid shows: every day of every program week.
    public var dayCount: Int { lastWeek * 7 }

    /// Every program day from the start date, with the session on that day (the first one if
    /// a reschedule put two on a day). Sessions moved outside the program weeks are not shown.
    public func programDays(calendar: Calendar) -> [ProgramDay] {
        let start = calendar.startOfDay(for: startDate)
        var byDay: [Date: ScheduledWorkout] = [:]
        for workout in sortedWorkouts {
            let day = calendar.startOfDay(for: workout.date)
            if byDay[day] == nil { byDay[day] = workout }
        }
        return (0..<dayCount).compactMap { offset in
            guard let date = calendar.date(byAdding: .day, value: offset, to: start) else {
                return nil
            }
            let day = calendar.startOfDay(for: date)
            return ProgramDay(
                number: offset + 1, date: day, week: offset / 7 + 1, workout: byDay[day])
        }
    }

    /// 1-based program day of `day`, clamped to `1...dayCount`.
    public func dayNumber(of day: Date, calendar: Calendar) -> Int {
        let days =
            calendar.dateComponents(
                [.day], from: calendar.startOfDay(for: startDate),
                to: calendar.startOfDay(for: day)
            ).day ?? 0
        return min(max(days + 1, 1), dayCount)
    }
}

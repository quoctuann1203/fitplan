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

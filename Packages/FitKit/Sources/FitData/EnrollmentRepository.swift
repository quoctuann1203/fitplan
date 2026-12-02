import FitCore
import Foundation
import SwiftData

/// Stores the program calendar: one active `Enrollment` with its `ScheduledWorkout`s.
@MainActor
public final class EnrollmentRepository {
    private let context: ModelContext

    public init(context: ModelContext) {
        self.context = context
    }

    /// The running enrollment, or nil before the user starts a program.
    public func active() throws -> Enrollment? {
        let activeRaw = EnrollmentStatus.active.rawValue
        var descriptor = FetchDescriptor<Enrollment>(
            predicate: #Predicate { $0.statusRaw == activeRaw },
            sortBy: [SortDescriptor(\.createdAt, order: .reverse)])
        descriptor.fetchLimit = 1
        return try context.fetch(descriptor).first
    }

    /// Lays out `program` from `startDate` and makes it the active enrollment. A running
    /// enrollment is marked abandoned and kept with its history. Throws what
    /// `ProgramEngine.schedule` throws; nothing is saved then.
    @discardableResult
    public func enroll(
        program: ProgramDefinition, preferences: TrainingPreferences, startDate: Date, now: Date,
        calendar: Calendar, engine: ProgramEngine = ProgramEngine()
    ) throws -> Enrollment {
        let plan = try engine.schedule(
            program: program, preferences: preferences, startDate: startDate, calendar: calendar)

        if let running = try active() {
            running.status = .abandoned
            running.endedAt = now
        }
        let enrollment = Enrollment(
            programID: program.id, startDate: calendar.startOfDay(for: startDate), createdAt: now,
            weekdays: Array(preferences.weekdays))
        context.insert(enrollment)
        for planned in plan {
            let workout = ScheduledWorkout(planned: planned)
            context.insert(workout)
            workout.enrollment = enrollment
        }
        try context.save()
        return enrollment
    }

    /// Sessions of the active enrollment on `day`'s calendar date.
    public func workouts(on day: Date, calendar: Calendar) throws -> [ScheduledWorkout] {
        let start = calendar.startOfDay(for: day)
        return try active()?.sortedWorkouts.filter { $0.date == start } ?? []
    }

    /// The first still-planned session of the active enrollment on or after `day`.
    public func nextPlanned(from day: Date, calendar: Calendar) throws -> ScheduledWorkout? {
        let start = calendar.startOfDay(for: day)
        return try active()?.sortedWorkouts.first { $0.status == .planned && $0.date >= start }
    }

    public func markCompleted(_ workout: ScheduledWorkout, at date: Date) throws {
        workout.status = .completed
        workout.completedAt = date
        finishIfDone(workout.enrollment, at: date)
        try context.save()
    }

    public func markSkipped(_ workout: ScheduledWorkout, at date: Date) throws {
        workout.status = .skipped
        workout.completedAt = nil
        finishIfDone(workout.enrollment, at: date)
        try context.save()
    }

    /// An enrollment with no planned session left is completed.
    private func finishIfDone(_ enrollment: Enrollment?, at date: Date) {
        guard let enrollment, enrollment.status == .active,
            !enrollment.workouts.contains(where: { $0.status == .planned })
        else { return }
        enrollment.status = .completed
        enrollment.endedAt = date
    }
}

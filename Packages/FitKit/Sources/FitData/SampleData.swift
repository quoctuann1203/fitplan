import FitCore
import Foundation
import SwiftData

/// Sample data for SwiftUI previews: the reference user (male, 26 y in 2026, 168 cm, 69 kg,
/// waist 84, neck 37).
public enum SampleData {
    /// Fills `context` with a profile, a baseline measurement and a baseline fitness test.
    @MainActor
    public static func insert(into context: ModelContext, now: Date = .now) throws {
        let profile = try ProfileRepository(context: context).save(
            ProfileInput(sex: .male, birthYear: 2000, heightCm: 168), programStartDate: now,
            now: now)
        let measurements = MeasurementRepository(context: context)
        try measurements.addMeasurement(
            kind: .baseline, date: now, weightKg: 69, waistCm: 84, neckCm: 37, profile: profile)
        try measurements.addFitnessTest(
            kind: .baseline, date: now, pushUps: 15, squatsIn60s: 35, plankSeconds: 45)
    }

    /// Puts the profile on `program` in its second week, 3 days a week. `trainsToday` picks
    /// training days that include (or avoid) today's weekday, so previews can show both a
    /// training day and a rest day. Past sessions are completed, except the first one, skipped.
    /// Call after `insert(into:now:)`.
    @MainActor
    @discardableResult
    public static func insertProgram(
        _ program: ProgramDefinition, into context: ModelContext, trainsToday: Bool = true,
        now: Date = .now, calendar: Calendar = .current
    ) throws -> Enrollment {
        guard let profile = try ProfileRepository(context: context).current() else {
            throw FormulaError.outOfRange(field: "profile")
        }
        let today = calendar.startOfDay(for: now)
        let weekday = calendar.component(.weekday, from: today)
        let first = trainsToday ? 0 : 1
        var preferences = profile.preferences
        preferences.daysPerWeek = 3
        preferences.weekdays = Set(
            [first, first + 2, first + 4].map { (weekday - 1 + $0) % 7 + 1 })
        profile.preferences = preferences
        let start = calendar.date(byAdding: .day, value: -7, to: today) ?? today
        profile.programStartDate = start

        let repository = EnrollmentRepository(context: context)
        let enrollment = try repository.enroll(
            program: program, preferences: preferences, startDate: start, now: start,
            calendar: calendar)
        for (index, workout) in enrollment.sortedWorkouts.filter({ $0.date < today }).enumerated() {
            if index == 0 {
                try repository.markSkipped(workout, at: workout.date)
            } else {
                try repository.markCompleted(workout, at: workout.date)
            }
        }
        return enrollment
    }

    /// In-memory container with the reference user on `program` (see `insertProgram`).
    /// For previews and the `-sampleProgram` DEBUG launch only.
    @MainActor
    public static func makePreviewContainer(
        program: ProgramDefinition?, trainsToday: Bool = true
    ) -> ModelContainer {
        let container = makePreviewContainer()
        if let program {
            do {
                try insertProgram(program, into: container.mainContext, trainsToday: trainsToday)
            } catch {
                fatalError("Could not build preview program: \(error)")
            }
        }
        return container
    }

    /// In-memory container pre-filled with `insert(into:now:)`. For previews only.
    @MainActor
    public static func makePreviewContainer() -> ModelContainer {
        do {
            let container = try makeContainer(inMemory: true)
            try insert(into: container.mainContext)
            return container
        } catch {
            fatalError("Could not build preview container: \(error)")
        }
    }
}

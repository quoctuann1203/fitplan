import FitCore
import Foundation
import SwiftData
import Testing

@testable import FitData

private let vietnam: Calendar = {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(identifier: "Asia/Ho_Chi_Minh")!
    return calendar
}()

private func date(_ y: Int, _ m: Int, _ d: Int, hour: Int = 0) -> Date {
    vietnam.date(from: DateComponents(year: y, month: m, day: d, hour: hour))!
}

/// `content/programs/home-recomp-12w.json` from the source tree.
private func homeRecomp() throws -> ProgramDefinition {
    let url = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent()  // FitDataTests
        .deletingLastPathComponent()  // Tests
        .deletingLastPathComponent()  // FitKit
        .deletingLastPathComponent()  // Packages
        .deletingLastPathComponent()  // repo root
        .appendingPathComponent("content/programs/home-recomp-12w.json")
    return try JSONDecoder().decode(ProgramDefinition.self, from: Data(contentsOf: url))
}

private func threeDays() -> TrainingPreferences {
    var prefs = TrainingPreferences.defaults
    prefs.daysPerWeek = 3
    prefs.weekdays = TrainingPreferences.defaultWeekdays(for: 3)
    return prefs
}

@Suite("EnrollmentRepository")
@MainActor
struct EnrollmentRepositoryTests {
    /// Kept alive for the test: a `ModelContext` does not retain its container.
    let container: ModelContainer
    var context: ModelContext { container.mainContext }
    var repo: EnrollmentRepository { EnrollmentRepository(context: context) }

    init() throws { container = try makeContainer(inMemory: true) }

    @discardableResult
    private func enrollMonday() throws -> Enrollment {
        // Monday 7 Dec 2026, Mon/Wed/Fri.
        try repo.enroll(
            program: homeRecomp(), preferences: threeDays(), startDate: date(2026, 12, 7, hour: 9),
            now: date(2026, 12, 6), calendar: vietnam)
    }

    @Test func noActiveEnrollmentAtFirst() throws {
        #expect(try repo.active() == nil)
        #expect(try repo.workouts(on: date(2026, 12, 7), calendar: vietnam).isEmpty)
    }

    @Test func enrollStoresWholeSchedule() throws {
        try enrollMonday()

        // Read back through a separate context: it was saved.
        let other = EnrollmentRepository(context: ModelContext(container))
        let enrollment = try #require(try other.active())
        #expect(enrollment.programID == "home-recomp-12w")
        #expect(enrollment.startDate == date(2026, 12, 7))
        #expect(enrollment.weekdays == [2, 4, 6])
        let workouts = enrollment.sortedWorkouts
        #expect(workouts.count == 36)
        #expect(workouts.allSatisfy { $0.status == .planned && $0.date == $0.originalDate })
        #expect(workouts.first?.templateID == "fullbody-a")
        #expect(workouts.filter(\.deload).map(\.week).uniqued() == [4, 8])
        #expect(workouts.compactMap(\.test) == [.checkpoint, .checkpoint, .final])
    }

    @Test func storedWorkoutRoundTripsToPlanned() throws {
        let program = try homeRecomp()
        let plan = try ProgramEngine().schedule(
            program: program, preferences: threeDays(), startDate: date(2026, 12, 7),
            calendar: vietnam)
        let enrollment = try enrollMonday()
        #expect(enrollment.sortedWorkouts.map(\.planned) == plan)
    }

    @Test func workoutsOnADay() throws {
        try enrollMonday()
        let wednesday = try repo.workouts(on: date(2026, 12, 9, hour: 18), calendar: vietnam)
        #expect(wednesday.map(\.templateID) == ["fullbody-b"])
        #expect(try repo.workouts(on: date(2026, 12, 8), calendar: vietnam).isEmpty)
    }

    @Test func nextPlannedSkipsDoneSessions() throws {
        try enrollMonday()
        let first = try #require(try repo.nextPlanned(from: date(2026, 12, 7), calendar: vietnam))
        #expect(first.date == date(2026, 12, 7))
        try repo.markCompleted(first, at: date(2026, 12, 7, hour: 19))
        #expect(first.completedAt == date(2026, 12, 7, hour: 19))

        let second = try #require(try repo.nextPlanned(from: date(2026, 12, 7), calendar: vietnam))
        #expect(second.date == date(2026, 12, 9))
        try repo.markSkipped(second, at: date(2026, 12, 9, hour: 22))
        #expect(
            try repo.nextPlanned(from: date(2026, 12, 7), calendar: vietnam)?.date
                == date(2026, 12, 11))
    }

    @Test func reEnrollAbandonsPreviousAndKeepsIt() throws {
        let first = try enrollMonday()
        let second = try repo.enroll(
            program: homeRecomp(), preferences: threeDays(), startDate: date(2027, 1, 4),
            now: date(2027, 1, 3), calendar: vietnam)
        #expect(try repo.active()?.id == second.id)
        #expect(first.status == .abandoned)
        #expect(first.endedAt == date(2027, 1, 3))
        #expect(try context.fetchCount(FetchDescriptor<Enrollment>()) == 2)
        #expect(try context.fetchCount(FetchDescriptor<ScheduledWorkout>()) == 72)
    }

    @Test func invalidPreferencesSaveNothing() throws {
        var prefs = threeDays()
        prefs.weekdays = [2]
        #expect(throws: FormulaError.outOfRange(field: "weekdays")) {
            try repo.enroll(
                program: homeRecomp(), preferences: prefs, startDate: date(2026, 12, 7),
                now: date(2026, 12, 6), calendar: vietnam)
        }
        #expect(try context.fetchCount(FetchDescriptor<Enrollment>()) == 0)
    }

    @Test func finishingEverySessionCompletesEnrollment() throws {
        let enrollment = try enrollMonday()
        let workouts = enrollment.sortedWorkouts
        for workout in workouts.dropLast() {
            try repo.markCompleted(workout, at: workout.date)
        }
        #expect(enrollment.status == .active)
        let last = try #require(workouts.last)
        try repo.markCompleted(last, at: date(2027, 3, 1))
        #expect(enrollment.status == .completed)
        #expect(enrollment.endedAt == date(2027, 3, 1))
        #expect(try repo.active() == nil)
    }

    @Test func deletingEnrollmentDeletesWorkouts() throws {
        let enrollment = try enrollMonday()
        context.delete(enrollment)
        try context.save()
        #expect(try context.fetchCount(FetchDescriptor<ScheduledWorkout>()) == 0)
    }
}

@Suite("Migration V1 → V2")
@MainActor
struct MigrationTests {
    @Test func v1StoreOpensOnV2WithDataKept() throws {
        let directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("fitplan-migration-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        let url = directory.appendingPathComponent("store.sqlite")

        // A store written by the V1 app.
        do {
            let v1 = Schema(versionedSchema: SchemaV1.self)
            let container = try ModelContainer(
                for: v1, configurations: [ModelConfiguration(schema: v1, url: url)])
            let profile = try ProfileRepository(context: container.mainContext).save(
                ProfileInput(sex: .male, birthYear: 2000, heightCm: 168),
                programStartDate: date(2026, 12, 7), now: date(2026, 12, 6), calendar: vietnam)
            try MeasurementRepository(context: container.mainContext).addMeasurement(
                kind: .baseline, date: date(2026, 12, 6), weightKg: 69, waistCm: 84, neckCm: 37,
                profile: profile)
        }

        let container = try makeContainer(url: url)
        let context = container.mainContext
        let profile = try #require(try ProfileRepository(context: context).current())
        #expect(profile.heightCm == 168)
        #expect(profile.programStartDate == date(2026, 12, 7))
        #expect(try context.fetchCount(FetchDescriptor<BodyMeasurement>()) == 1)
        #expect(try context.fetchCount(FetchDescriptor<Enrollment>()) == 0)

        try EnrollmentRepository(context: context).enroll(
            program: homeRecomp(), preferences: profile.preferences,
            startDate: profile.programStartDate, now: date(2026, 12, 7), calendar: vietnam)
        #expect(try context.fetchCount(FetchDescriptor<ScheduledWorkout>()) == 36)
    }
}

extension Array where Element: Hashable {
    fileprivate func uniqued() -> [Element] {
        var seen = Set<Element>()
        return filter { seen.insert($0).inserted }
    }
}

import FitCore
import Foundation
import SwiftData
import Testing

@testable import FitData

/// 15 Jan 2027.
private let day0 = Date(timeIntervalSince1970: 1_800_000_000)
private let calendar: Calendar = {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(identifier: "Asia/Ho_Chi_Minh")!
    return calendar
}()
private func day(_ n: Int) -> Date { day0.addingTimeInterval(Double(n) * 86_400) }

/// Each test gets a fresh in-memory store. The suite instance keeps the container alive:
/// a `ModelContext` does not retain its container, so dropping it crashes SwiftData.
@MainActor
private protocol InMemoryStore {
    var container: ModelContainer { get }
}

extension InMemoryStore {
    var context: ModelContext { container.mainContext }
}

@MainActor
@discardableResult
private func referenceProfile(_ context: ModelContext) throws -> UserProfile {
    try ProfileRepository(context: context).save(
        ProfileInput(sex: .male, birthYear: 2000, heightCm: 168), programStartDate: day0,
        now: day0, calendar: calendar)
}

@Suite("Schema")
@MainActor
struct SchemaTests: InMemoryStore {
    let container: ModelContainer

    init() throws { container = try makeContainer(inMemory: true) }

    @Test func migrationPlanRunsV1ToV3() {
        #expect(
            FitMigrationPlan.schemas.map { ObjectIdentifier($0) } == [
                ObjectIdentifier(SchemaV1.self), ObjectIdentifier(SchemaV2.self),
                ObjectIdentifier(SchemaV3.self),
            ])
        #expect(FitMigrationPlan.stages.count == 2)
        #expect(SchemaV1.versionIdentifier == Schema.Version(1, 0, 0))
        #expect(SchemaV2.versionIdentifier == Schema.Version(2, 0, 0))
        #expect(SchemaV3.versionIdentifier == Schema.Version(3, 0, 0))
        #expect(CurrentSchema.self == SchemaV3.self)
    }

    @Test func inMemoryContainerStartsEmpty() throws {
        #expect(try context.fetchCount(FetchDescriptor<UserProfile>()) == 0)
        #expect(try context.fetchCount(FetchDescriptor<BodyMeasurement>()) == 0)
        #expect(try context.fetchCount(FetchDescriptor<FitnessTest>()) == 0)
        #expect(try context.fetchCount(FetchDescriptor<Enrollment>()) == 0)
        #expect(try context.fetchCount(FetchDescriptor<ScheduledWorkout>()) == 0)
    }

    @Test func enumsRoundTripThroughRawStorage() throws {
        let profile = try referenceProfile(context)
        profile.sex = .female
        #expect(profile.sexRaw == "female")
        #expect(profile.sex == .female)
    }
}

@Suite("ProfileRepository")
@MainActor
struct ProfileRepositoryTests: InMemoryStore {
    let container: ModelContainer

    init() throws { container = try makeContainer(inMemory: true) }

    @Test func currentIsNilBeforeOnboarding() throws {
        #expect(try ProfileRepository(context: context).current() == nil)
    }

    @Test func saveCreatesProfile() throws {
        try referenceProfile(context)

        // Visible from a separate context → it was saved, not just inserted.
        let other = ModelContext(container)
        let profile = try #require(try ProfileRepository(context: other).current())
        #expect(profile.sex == .male)
        #expect(profile.birthYear == 2000)
        #expect(profile.heightCm == 168)
        #expect(profile.programStartDate == day0)
    }

    @Test func saveTwiceUpdatesSingleProfile() throws {
        let repo = ProfileRepository(context: context)
        let first = try referenceProfile(context)
        let second = try repo.save(
            ProfileInput(sex: .male, birthYear: 1999, heightCm: 169), programStartDate: day(7),
            now: day(7), calendar: calendar)

        #expect(first.id == second.id)
        #expect(try context.fetchCount(FetchDescriptor<UserProfile>()) == 1)
        #expect(try repo.current()?.birthYear == 1999)
        #expect(try repo.current()?.createdAt == day0)
    }

    @Test func saveRejectsInvalidInput() throws {
        let repo = ProfileRepository(context: context)
        #expect(throws: FormulaError.outOfRange(field: "ageYears")) {
            try repo.save(
                ProfileInput(sex: .male, birthYear: 2020, heightCm: 168), programStartDate: day0,
                now: day0, calendar: calendar)
        }
        #expect(throws: FormulaError.notPositive(field: "heightCm")) {
            try repo.save(
                ProfileInput(sex: .male, birthYear: 2000, heightCm: 0), programStartDate: day0,
                now: day0, calendar: calendar)
        }
        #expect(try repo.current() == nil)
    }
}

@Suite("MeasurementRepository")
@MainActor
struct MeasurementRepositoryTests: InMemoryStore {
    let container: ModelContainer

    init() throws { container = try makeContainer(inMemory: true) }

    @Test func storesBodyFatAtMeasurementTime() throws {
        let profile = try referenceProfile(context)
        let repo = MeasurementRepository(context: context)

        let m = try repo.addMeasurement(
            kind: .baseline, date: day0, weightKg: 69, waistCm: 84, neckCm: 37, profile: profile)
        let bodyFat = try #require(m.bodyFatPercent)
        #expect(abs(bodyFat - 18.1) <= 0.05)

        // Changing the profile later does not rewrite the stored value.
        profile.heightCm = 180
        #expect(try repo.baselineMeasurement()?.bodyFatPercent == bodyFat)
    }

    @Test func rejectsInvalidMeasurementWithoutSaving() throws {
        let profile = try referenceProfile(context)
        let repo = MeasurementRepository(context: context)

        #expect(throws: FormulaError.inconsistentCircumferences) {
            try repo.addMeasurement(
                kind: .weekly, date: day0, weightKg: 69, waistCm: 30, neckCm: 37, profile: profile)
        }
        #expect(throws: FormulaError.notPositive(field: "weightKg")) {
            try repo.addMeasurement(
                kind: .weekly, date: day0, weightKg: 0, waistCm: 84, neckCm: 37, profile: profile)
        }
        #expect(try repo.measurements().isEmpty)
    }

    @Test func femaleMeasurementNeedsHip() throws {
        let profile = try ProfileRepository(context: context).save(
            ProfileInput(sex: .female, birthYear: 2000, heightCm: 165), programStartDate: day0,
            now: day0, calendar: calendar)
        let repo = MeasurementRepository(context: context)

        #expect(throws: FormulaError.missingHip) {
            try repo.addMeasurement(
                kind: .baseline, date: day0, weightKg: 58, waistCm: 70, neckCm: 32,
                profile: profile)
        }
        let m = try repo.addMeasurement(
            kind: .baseline, date: day0, weightKg: 58, waistCm: 70, neckCm: 32, hipCm: 95,
            profile: profile)
        #expect(m.hipCm == 95)
    }

    @Test func queriesOrderAndFilterByKind() throws {
        let profile = try referenceProfile(context)
        let repo = MeasurementRepository(context: context)

        // Inserted out of order on purpose.
        try repo.addMeasurement(
            kind: .weekly, date: day(14), weightKg: 68, waistCm: 82, neckCm: 37, profile: profile)
        try repo.addMeasurement(
            kind: .baseline, date: day0, weightKg: 69, waistCm: 84, neckCm: 37, profile: profile)
        try repo.addMeasurement(
            kind: .weekly, date: day(7), weightKg: 68.5, waistCm: 83, neckCm: 37, profile: profile)

        #expect(try repo.measurements().map(\.date) == [day0, day(7), day(14)])
        #expect(try repo.latestMeasurement()?.date == day(14))
        #expect(try repo.latestMeasurement(kind: .baseline)?.date == day0)
        #expect(try repo.latestMeasurement(kind: .final) == nil)
        #expect(try repo.baselineMeasurement()?.weightKg == 69)
    }

    @Test func deleteRemovesMeasurement() throws {
        let profile = try referenceProfile(context)
        let repo = MeasurementRepository(context: context)
        let m = try repo.addMeasurement(
            kind: .weekly, date: day0, weightKg: 69, waistCm: 84, neckCm: 37, profile: profile)

        try repo.delete(m)
        #expect(try repo.measurements().isEmpty)
    }

    @Test func fitnessTestsStoredInDateOrder() throws {
        let repo = MeasurementRepository(context: context)
        try repo.addFitnessTest(
            kind: .final, date: day(84), pushUps: 30, squatsIn60s: 50, plankSeconds: 90)
        try repo.addFitnessTest(
            kind: .baseline, date: day0, pushUps: 15, squatsIn60s: 35, plankSeconds: 45)

        let tests = try repo.fitnessTests()
        #expect(tests.map(\.kind) == [.baseline, .final])
        #expect(tests.last?.pushUps == 30)
    }

    @Test func fitnessTestKeepsTableRows() throws {
        let repo = MeasurementRepository(context: context)
        try repo.addFitnessTest(
            kind: .weekly, date: day0, pushUps: 12, squatsIn60s: 30, plankSeconds: 40,
            tableRows: 8)
        try repo.addFitnessTest(
            kind: .weekly, date: day(1), pushUps: 12, squatsIn60s: 30, plankSeconds: 40)
        #expect(try repo.fitnessTests().map(\.tableRows) == [8, nil])
        #expect(throws: FormulaError.outOfRange(field: "tableRows")) {
            try repo.addFitnessTest(
                kind: .weekly, date: day0, pushUps: 1, squatsIn60s: 1, plankSeconds: 1,
                tableRows: -1)
        }
    }

    @Test func fitnessTestRejectsNegativeValues() throws {
        let repo = MeasurementRepository(context: context)
        #expect(throws: FormulaError.outOfRange(field: "plankSeconds")) {
            try repo.addFitnessTest(
                kind: .baseline, date: day0, pushUps: 10, squatsIn60s: 30, plankSeconds: -1)
        }
        #expect(try repo.fitnessTests().isEmpty)
    }
}

@Suite("SampleData")
@MainActor
struct SampleDataTests: InMemoryStore {
    let container = SampleData.makePreviewContainer()

    @Test func previewContainerHasReferenceUser() throws {
        let profile = try #require(try ProfileRepository(context: context).current())
        #expect(profile.sex == .male)
        #expect(profile.birthYear == 2000)
        #expect(profile.heightCm == 168)

        let baseline = try #require(
            try MeasurementRepository(context: context).baselineMeasurement())
        #expect(baseline.weightKg == 69)
        #expect(baseline.waistCm == 84)
        #expect(baseline.neckCm == 37)
        #expect(try MeasurementRepository(context: context).fitnessTests().count == 1)
    }
}

@Suite("Profile preferences and PAR-Q")
@MainActor
struct ProfilePreferencesTests: InMemoryStore {
    let container: ModelContainer

    init() throws { container = try makeContainer(inMemory: true) }

    @Test func preferencesAndParqRoundTrip() throws {
        let prefs = TrainingPreferences(
            daysPerWeek: 4, weekdays: [2, 3, 5, 7], sessionMinutes: 60, reminderHour: 7,
            reminderMinute: 15, equipment: [.mat, .dumbbell])
        var parq = Array(repeating: false, count: 7)
        parq[3] = true
        try ProfileRepository(context: context).save(
            ProfileInput(
                sex: .male, birthYear: 2000, heightCm: 168, preferences: prefs, parqAnswers: parq),
            programStartDate: day0, now: day0, calendar: calendar)

        let other = ModelContext(container)
        let profile = try #require(try ProfileRepository(context: other).current())
        #expect(profile.preferences == prefs)
        #expect(profile.weekdays == [2, 3, 5, 7])
        #expect(profile.parqAnswers == parq)
        #expect(profile.parqNeedsDoctor)
        #expect(profile.ageYears(at: day0, calendar: calendar) == 27)
    }

    @Test func rejectsInvalidPreferences() throws {
        var prefs = TrainingPreferences.defaults
        prefs.weekdays = [2, 3]
        let repo = ProfileRepository(context: context)
        #expect(throws: FormulaError.outOfRange(field: "weekdays")) {
            try repo.save(
                ProfileInput(sex: .male, birthYear: 2000, heightCm: 168, preferences: prefs),
                programStartDate: day0, now: day0, calendar: calendar)
        }
        #expect(try repo.current() == nil)
    }

    @Test func rejectsWrongParqCount() throws {
        let repo = ProfileRepository(context: context)
        #expect(throws: FormulaError.outOfRange(field: "parqAnswers")) {
            try repo.save(
                ProfileInput(sex: .male, birthYear: 2000, heightCm: 168, parqAnswers: [false]),
                programStartDate: day0, now: day0, calendar: calendar)
        }
    }
}

@Suite("Migration V2 → V3")
@MainActor
struct MigrationV3Tests {
    /// A store written by SchemaV2 opens on the current schema with its rows kept.
    @Test func v2StoreOpensOnV3() throws {
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("fitplan-migration-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dir) }
        let url = dir.appendingPathComponent("store.sqlite")

        do {
            let schema = Schema(versionedSchema: SchemaV2.self)
            let v2 = try ModelContainer(
                for: schema, configurations: [ModelConfiguration(schema: schema, url: url)])
            v2.mainContext.insert(
                SchemaV1.FitnessTest(
                    date: day0, kind: .baseline, pushUps: 15, squatsIn60s: 35, plankSeconds: 45))
            try v2.mainContext.save()
        }

        let v3 = try makeContainer(url: url)
        let tests = try MeasurementRepository(context: v3.mainContext).fitnessTests()
        #expect(tests.count == 1)
        #expect(tests.first?.pushUps == 15)
        #expect(tests.first?.tableRows == nil)
    }
}

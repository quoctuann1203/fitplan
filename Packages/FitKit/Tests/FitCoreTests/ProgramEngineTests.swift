import Foundation
import Testing

@testable import FitCore

/// `content/programs/home-recomp-12w.json`, read from the source tree: the built copy stays
/// empty until every exercise is reviewed.
private func homeRecomp() throws -> ProgramDefinition {
    let url = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent()  // FitCoreTests
        .deletingLastPathComponent()  // Tests
        .deletingLastPathComponent()  // FitKit
        .deletingLastPathComponent()  // Packages
        .deletingLastPathComponent()  // repo root
        .appendingPathComponent("content/programs/home-recomp-12w.json")
    return try JSONDecoder().decode(ProgramDefinition.self, from: Data(contentsOf: url))
}

private func vietnamCalendar() throws -> Calendar {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = try #require(TimeZone(identifier: "Asia/Ho_Chi_Minh"))
    return calendar
}

private func date(_ y: Int, _ m: Int, _ d: Int, hour: Int = 0, in calendar: Calendar) throws
    -> Date
{
    try #require(calendar.date(from: DateComponents(year: y, month: m, day: d, hour: hour)))
}

private func preferences(days: Int, minutes: Int = 45, equipment: Set<Equipment> = [.mat])
    -> TrainingPreferences
{
    TrainingPreferences(
        daysPerWeek: days, weekdays: TrainingPreferences.defaultWeekdays(for: days),
        sessionMinutes: minutes, reminderHour: 18, reminderMinute: 30, equipment: equipment)
}

private let dumbbellExercises: Set<String> = [
    "goblet-squat", "dumbbell-floor-press", "dumbbell-romanian-deadlift",
    "dumbbell-shoulder-press", "one-arm-dumbbell-row",
]

@Suite("ProgramEngine.schedule")
struct ProgramScheduleTests {
    let engine = ProgramEngine()

    @Test func programDecodes() throws {
        let program = try homeRecomp()
        #expect(program.weeks == 12)
        #expect(program.phases.map(\.id) == ["foundation", "build", "peak"])
        #expect(
            program.templates.map(\.id) == ["fullbody-a", "fullbody-b", "fullbody-c", "cardio-z2"])
    }

    @Test(arguments: [3, 4, 5])
    func sessionCountMatchesDaysPerWeek(days: Int) throws {
        let calendar = try vietnamCalendar()
        let plan = try engine.schedule(
            program: homeRecomp(), preferences: preferences(days: days),
            startDate: date(2026, 12, 7, in: calendar), calendar: calendar)
        #expect(plan.count == days * 12)
        for week in 1...12 {
            #expect(plan.filter { $0.week == week }.count == days, "week \(week)")
        }
    }

    @Test(arguments: [3, 4, 5])
    func templatesFollowLayoutEveryWeek(days: Int) throws {
        let program = try homeRecomp()
        let calendar = try vietnamCalendar()
        let plan = try engine.schedule(
            program: program, preferences: preferences(days: days),
            startDate: date(2026, 12, 7, in: calendar), calendar: calendar)
        let layout = try #require(program.layout(daysPerWeek: days)).templates
        for week in 1...12 {
            #expect(plan.filter { $0.week == week }.map(\.templateID) == layout, "week \(week)")
        }
    }

    @Test func phasesFollowWeeks() throws {
        let calendar = try vietnamCalendar()
        let plan = try engine.schedule(
            program: homeRecomp(), preferences: preferences(days: 3),
            startDate: date(2026, 12, 7, in: calendar), calendar: calendar)
        #expect(plan.filter { (1...4).contains($0.week) }.allSatisfy { $0.phaseID == "foundation" })
        #expect(plan.filter { (5...8).contains($0.week) }.allSatisfy { $0.phaseID == "build" })
        #expect(plan.filter { (9...12).contains($0.week) }.allSatisfy { $0.phaseID == "peak" })
    }

    @Test(arguments: [3, 4, 5])
    func deloadAndTestWeeks(days: Int) throws {
        let calendar = try vietnamCalendar()
        let plan = try engine.schedule(
            program: homeRecomp(), preferences: preferences(days: days),
            startDate: date(2026, 12, 7, in: calendar), calendar: calendar)
        #expect(Set(plan.filter(\.deload).map(\.week)) == [4, 8])

        let tests = plan.filter { $0.test != nil }
        #expect(tests.map(\.week) == [4, 8, 12])
        #expect(tests.map(\.test) == [.checkpoint, .checkpoint, .final])
        #expect(tests.allSatisfy { $0.sessionInWeek == days }, "test is the week's last session")
    }

    @Test func startingMidWeekKeepsEverySession() throws {
        let calendar = try vietnamCalendar()
        // Wednesday 2 Dec 2026, Mon/Wed/Fri, started in the evening.
        let start = try date(2026, 12, 2, hour: 20, in: calendar)
        let plan = try engine.schedule(
            program: homeRecomp(), preferences: preferences(days: 3), startDate: start,
            calendar: calendar)
        let week1 = plan.filter { $0.week == 1 }
        #expect(
            week1.map(\.date) == [
                try date(2026, 12, 2, in: calendar), try date(2026, 12, 4, in: calendar),
                try date(2026, 12, 7, in: calendar),
            ])
        #expect(week1.map(\.templateID) == ["fullbody-a", "fullbody-b", "fullbody-c"])
        let last = try #require(plan.last)
        #expect(last.date < (try date(2027, 2, 24, in: calendar)), "within 12 × 7 days")
        #expect(plan.count == 36)
    }

    @Test func crossesNewYear() throws {
        let calendar = try vietnamCalendar()
        let plan = try engine.schedule(
            program: homeRecomp(), preferences: preferences(days: 3),
            startDate: date(2026, 12, 28, in: calendar), calendar: calendar)
        #expect(
            plan.prefix(3).map(\.date) == [
                try date(2026, 12, 28, in: calendar), try date(2026, 12, 30, in: calendar),
                try date(2027, 1, 1, in: calendar),
            ])
        #expect(zip(plan, plan.dropFirst()).allSatisfy { $0.date < $1.date })
        #expect(plan.allSatisfy { calendar.startOfDay(for: $0.date) == $0.date })
    }

    @Test func customWeekdays() throws {
        let calendar = try vietnamCalendar()
        var prefs = preferences(days: 3)
        prefs.weekdays = [3, 5, 7]  // Tue/Thu/Sat
        let plan = try engine.schedule(
            program: homeRecomp(), preferences: prefs,
            startDate: date(2026, 12, 7, in: calendar), calendar: calendar)
        #expect(Set(plan.map { calendar.component(.weekday, from: $0.date) }) == [3, 5, 7])
    }

    @Test func rejectsInvalidPreferences() throws {
        let calendar = try vietnamCalendar()
        var prefs = preferences(days: 4)
        prefs.weekdays = [2, 4]
        #expect(throws: FormulaError.outOfRange(field: "weekdays")) {
            try engine.schedule(
                program: homeRecomp(), preferences: prefs,
                startDate: date(2026, 12, 7, in: calendar), calendar: calendar)
        }
    }
}

@Suite("ProgramEngine.outline")
struct ProgramOutlineTests {
    let engine = ProgramEngine()

    private func workout(
        week: Int, template: String, days: Int = 3, minutes: Int = 45
    ) throws -> PlannedWorkout {
        let calendar = try vietnamCalendar()
        let plan = try engine.schedule(
            program: homeRecomp(), preferences: preferences(days: days, minutes: minutes),
            startDate: date(2026, 12, 7, in: calendar), calendar: calendar)
        return try #require(plan.first { $0.week == week && $0.templateID == template })
    }

    private func strength(_ outline: WorkoutOutline) throws -> (
        [PlannedExercise], ProgramDefinition.Finisher?
    ) {
        guard case .strength(let exercises, let finisher) = outline.main else {
            Issue.record("expected strength, got \(outline.main)")
            return ([], nil)
        }
        return (exercises, finisher)
    }

    @Test func titlesAndRanges() throws {
        let program = try homeRecomp()
        #expect(program.title(for: try workout(week: 1, template: "fullbody-a")) == "Toàn thân A")
        #expect(
            program.title(for: try workout(week: 4, template: "fullbody-c")) == "Kiểm tra thể lực")
        #expect(
            program.title(for: try workout(week: 12, template: "fullbody-c"))
                == "Kiểm tra cuối chương trình")
        #expect(ProgramDefinition.Range(min: 8, max: 12).closed == 8...12)
        #expect(ProgramDefinition.Range(min: 12, max: 8).closed == 8...12)
    }

    @Test func exerciseCountPerKind() throws {
        let program = try homeRecomp()
        let strength = try engine.outline(
            for: workout(week: 1, template: "fullbody-a"), program: program, sessionMinutes: 45,
            canDo: { _ in true })
        #expect(strength.exerciseCount == 5)
        let cardio = try engine.outline(
            for: workout(week: 1, template: "cardio-z2", days: 4), program: program,
            sessionMinutes: 45, canDo: { _ in true })
        #expect(cardio.exerciseCount == 1)
        let test = try engine.outline(
            for: workout(week: 4, template: "fullbody-c"), program: program, sessionMinutes: 45,
            canDo: { _ in true })
        #expect(test.exerciseCount == 4)
    }

    @Test func foundationIsBodyweightWithPhaseTargets() throws {
        let outline = try engine.outline(
            for: workout(week: 1, template: "fullbody-a"), program: homeRecomp(),
            sessionMinutes: 45, canDo: { _ in true })
        let (exercises, finisher) = try strength(outline)
        #expect(
            exercises.map(\.exerciseID) == [
                "bodyweight-squat", "push-up", "inverted-table-row", "glute-bridge", "plank",
            ])
        #expect(exercises.allSatisfy { !dumbbellExercises.contains($0.exerciseID) })
        #expect(exercises.allSatisfy { $0.sets == 2 })
        #expect(exercises.allSatisfy { $0.reps == .init(min: 10, max: 15) })
        #expect(exercises.allSatisfy { $0.restSeconds == .init(min: 60, max: 90) })
        #expect(finisher == nil)
        #expect(outline.warmup.minutes == 5 && outline.cooldown.minutes == 5)
        #expect(outline.loadPercent == nil)
    }

    @Test func thirtyMinutesDropsAccessoriesAndFinisher() throws {
        let program = try homeRecomp()
        let planned = try workout(week: 9, template: "fullbody-c", minutes: 30)
        let (short, shortFinisher) = try strength(
            engine.outline(for: planned, program: program, sessionMinutes: 30, canDo: { _ in true })
        )
        #expect(short.map(\.slotID) == ["single-leg", "push", "pull"])
        #expect(short.allSatisfy { !$0.accessory && $0.sets == 3 })
        #expect(shortFinisher == nil)

        let (full, fullFinisher) = try strength(
            engine.outline(for: planned, program: program, sessionMinutes: 45, canDo: { _ in true })
        )
        #expect(full.count == 6)
        #expect(fullFinisher?.minutes == .init(min: 8, max: 10))
    }

    @Test func sixtyMinutesUsesMaxSetsForMainSlotsOnly() throws {
        let (exercises, _) = try strength(
            engine.outline(
                for: workout(week: 5, template: "fullbody-b"), program: homeRecomp(),
                sessionMinutes: 60, canDo: { _ in true }))
        #expect(exercises.filter { !$0.accessory }.allSatisfy { $0.sets == 4 })
        #expect(exercises.filter(\.accessory).allSatisfy { $0.sets == 3 })
        #expect(exercises.allSatisfy { $0.reps == .init(min: 8, max: 12) })
    }

    @Test func dumbbellsWhenOwnedFallbackWhenNot() throws {
        let program = try homeRecomp()
        let planned = try workout(week: 6, template: "fullbody-a")
        let (withDumbbells, _) = try strength(
            engine.outline(for: planned, program: program, sessionMinutes: 45, canDo: { _ in true })
        )
        #expect(withDumbbells.first?.exerciseID == "goblet-squat")

        let (without, _) = try strength(
            engine.outline(
                for: planned, program: program, sessionMinutes: 45,
                canDo: { !dumbbellExercises.contains($0) && $0 != "band-row" }))
        #expect(
            without.map(\.exerciseID) == [
                "bulgarian-split-squat", "decline-push-up", "inverted-table-row",
                "single-leg-glute-bridge", "plank",
            ])
    }

    @Test func slotWithNoDoableOptionIsLeftOut() throws {
        let (exercises, _) = try strength(
            engine.outline(
                for: workout(week: 1, template: "fullbody-a"), program: homeRecomp(),
                sessionMinutes: 45, canDo: { $0 != "inverted-table-row" && $0 != "band-row" }))
        #expect(!exercises.map(\.slotID).contains("pull"))
    }

    @Test func deloadPinsTargetsAndLightensLoad() throws {
        let planned = try workout(week: 8, template: "fullbody-a")
        #expect(planned.deload)
        let outline = try engine.outline(
            for: planned, program: homeRecomp(), sessionMinutes: 60, canDo: { _ in true })
        let (exercises, _) = try strength(outline)
        #expect(exercises.allSatisfy { $0.sets == 3 })
        #expect(exercises.allSatisfy { $0.reps == .init(min: 8, max: 8) })
        #expect(exercises.allSatisfy { $0.restSeconds == .init(min: 90, max: 90) })
        #expect(outline.loadPercent == 70)
    }

    @Test func testSessionReplacesWorkout() throws {
        let planned = try workout(week: 12, template: "fullbody-c")
        #expect(planned.test == .final)
        let outline = try engine.outline(
            for: planned, program: homeRecomp(), sessionMinutes: 30, canDo: { _ in true })
        guard case .test(let test) = outline.main else {
            Issue.record("expected test")
            return
        }
        #expect(test.items.map(\.exercise).contains("push-up"))
        #expect(test.measurements == [.weight, .waist, .neck])
    }

    @Test(arguments: [(30, 20), (45, 35), (60, 50)])
    func cardioFillsTheSession(minutes: Int, cardioMinutes: Int) throws {
        let outline = try engine.outline(
            for: workout(week: 2, template: "cardio-z2", days: 5), program: homeRecomp(),
            sessionMinutes: minutes, canDo: { _ in false })
        guard case .cardio(let cardio, let length) = outline.main else {
            Issue.record("expected cardio")
            return
        }
        #expect(length == cardioMinutes)
        #expect(cardio.options.count == 1, "only walking needs no library exercise")
    }

    @Test func rejectsUnknownSessionLength() throws {
        let planned = try workout(week: 1, template: "fullbody-a")
        #expect(throws: ProgramError.unsupportedSessionLength(minutes: 50)) {
            try engine.outline(
                for: planned, program: homeRecomp(), sessionMinutes: 50, canDo: { _ in true })
        }
    }
}

import Foundation
import Testing

@testable import FitCore

private func program() throws -> ProgramDefinition {
    let url = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent()  // FitCoreTests
        .deletingLastPathComponent()  // Tests
        .deletingLastPathComponent()  // FitKit
        .deletingLastPathComponent()  // Packages
        .deletingLastPathComponent()  // repo root
        .appendingPathComponent("content/programs/home-recomp-12w.json")
    return try JSONDecoder().decode(ProgramDefinition.self, from: Data(contentsOf: url))
}

private let start = Date(timeIntervalSince1970: 1_800_000_000)

private func planned(week: Int, phase: String, template: String = "fullbody-a")
    -> PlannedWorkout
{
    PlannedWorkout(
        date: start, week: week, sessionInWeek: 1, phaseID: phase, templateID: template,
        deload: false, test: nil)
}

private func noTraits(_: String) -> ExerciseTraits? { nil }

@Suite("WorkoutSequence")
struct WorkoutSequenceTests {
    @Test func targetRisesThroughThePhase() throws {
        let foundation = try #require(try program().phase(id: "foundation"))  // weeks 1–4
        let reps = ProgramDefinition.Range(min: 10, max: 15)
        let values = (1...4).map {
            WorkoutSequence.target(in: reps, week: $0, phase: foundation)
        }
        #expect(values == [10, 12, 13, 15])
        #expect(WorkoutSequence.target(in: reps, week: 9, phase: foundation) == 15, "clamped")
        let single = ProgramDefinition.Range(min: 8, max: 8)
        #expect(WorkoutSequence.target(in: single, week: 3, phase: foundation) == 8)
        let hold = ProgramDefinition.Range(min: 20, max: 30)
        let holds = (1...4).map {
            WorkoutSequence.target(in: hold, week: $0, phase: foundation, step: 5)
        }
        #expect(holds == [20, 25, 25, 30])
        let odd = ProgramDefinition.Range(min: 21, max: 29)
        #expect(
            WorkoutSequence.target(in: odd, week: 1, phase: foundation, step: 5) == 21,
            "rounding stays inside the range")
    }

    @Test func fullSessionShape() throws {
        let program = try program()
        let session = planned(week: 1, phase: "foundation")
        let outline = try ProgramEngine().outline(
            for: session, program: program, sessionMinutes: 45, canDo: { _ in true })
        let steps = WorkoutSequence.steps(
            for: outline, planned: session, program: program, traits: noTraits)

        #expect(steps.first == .rest(RestStep(seconds: 10, getReady: true)))
        #expect(steps.last?.work?.section == .cooldown)
        #expect(
            !zip(steps, steps.dropFirst()).contains { $0.work == nil && $1.work == nil },
            "never two rests in a row")
        // Warm-up items run back to back.
        let warmup = steps.prefix { $0.work?.section != .main }.dropFirst()
        #expect(warmup.filter { $0.work?.section == .warmup }.count == outline.warmup.items.count)

        guard case .strength(let exercises, _) = outline.main else {
            Issue.record("expected strength")
            return
        }
        let main = steps.compactMap(\.work).filter { $0.section == .main }
        #expect(main.count == exercises.reduce(0) { $0 + $1.sets })
        #expect(main.allSatisfy { $0.target == .reps(10) }, "week 1 = bottom of 10–15")
        #expect(main.first?.set == 1)
        #expect(main.first?.setCount == exercises.first?.sets)
    }

    @Test func timedPerSideIsSplitIntoSides() throws {
        let program = try program()
        let session = planned(week: 3, phase: "foundation")
        let hold = PlannedExercise(
            slotID: "core", exerciseID: "side-plank", accessory: true, sets: 2,
            reps: .init(min: 10, max: 15), holdSeconds: .init(min: 20, max: 30),
            restSeconds: .init(min: 60, max: 90))
        let outline = WorkoutOutline(
            warmup: .init(minutes: 0, items: []), main: .strength(exercises: [hold], finisher: nil),
            cooldown: .init(minutes: 0, items: []), loadPercent: nil)
        let steps = WorkoutSequence.steps(
            for: outline, planned: session, program: program,
            traits: { _ in ExerciseTraits(timed: true, perSide: true) })

        // get ready, L, R, rest, L, R
        #expect(steps.count == 6)
        let work = steps.compactMap(\.work)
        #expect(work.map(\.side) == [.left, .right, .left, .right])
        #expect(work.allSatisfy { $0.target == .seconds(25) }, "week 3: 20 + 10 × 2/3 → 25")
        #expect(steps[3] == .rest(RestStep(seconds: 60)))
    }

    @Test func cardioPrefersTheHomeCircuit() throws {
        let program = try program()
        let session = planned(week: 2, phase: "foundation", template: "cardio-z2")
        let outline = try ProgramEngine().outline(
            for: session, program: program, sessionMinutes: 30, canDo: { _ in true })
        let steps = WorkoutSequence.steps(
            for: outline, planned: session, program: program, traits: noTraits)
        let cardio = steps.compactMap(\.work).filter { $0.section == .cardio }
        #expect(!cardio.isEmpty)
        #expect(cardio.allSatisfy { $0.target == .seconds(60) && $0.exerciseID != nil })
        #expect(cardio.count % 4 == 0, "whole rounds of the 4-move circuit")
    }

    @Test func testSessionUsesOpenTargets() throws {
        let program = try program()
        let session = PlannedWorkout(
            date: start, week: 4, sessionInWeek: 3, phaseID: "foundation",
            templateID: "fullbody-c", deload: true, test: .checkpoint)
        let outline = try ProgramEngine().outline(
            for: session, program: program, sessionMinutes: 45, canDo: { _ in true })
        let steps = WorkoutSequence.steps(
            for: outline, planned: session, program: program, traits: noTraits)
        let test = steps.compactMap(\.work).filter { $0.section == .test }
        #expect(test.map(\.target) == [.maxReps, .seconds(60), .maxHold, .maxReps])
    }

    @Test func estimate() {
        let steps: [PlayerStep] = [
            .rest(RestStep(seconds: 10, getReady: true)),
            .work(WorkStep(exerciseID: "a", section: .main, target: .reps(10))),
            .rest(RestStep(seconds: 60)),
            .work(WorkStep(exerciseID: "b", section: .main, target: .reps(10), repsPerSide: true)),
            .work(WorkStep(exerciseID: "c", section: .main, target: .seconds(30))),
            .work(WorkStep(exerciseID: "d", section: .test, target: .maxHold)),
        ]
        #expect(WorkoutSequence.estimatedSeconds(steps) == 10 + 30 + 60 + 60 + 30 + 60)
    }
}

@Suite("PlayerState")
struct PlayerStateTests {
    let steps: [PlayerStep] = [
        .rest(RestStep(seconds: 10, getReady: true)),
        .work(WorkStep(exerciseID: "squat", section: .warmup, target: .seconds(30))),
        .work(WorkStep(exerciseID: "push-up", section: .main, target: .reps(12))),
        .rest(RestStep(seconds: 60)),
        .work(WorkStep(exerciseID: "push-up", section: .main, target: .reps(12), set: 2)),
    ]

    @Test func startsWithACountdown() {
        let state = PlayerState(steps: steps, now: start)
        #expect(state.index == 0)
        #expect(state.remaining(at: start.addingTimeInterval(4)) == 6)
        #expect(state.workPosition == 1, "the rest points at the first exercise")
        #expect(state.workCount == 3)
        #expect(state.nextWork?.exerciseID == "squat")
    }

    @Test func tickCatchesUpOnEndedCountdowns() {
        var state = PlayerState(steps: steps, now: start)
        // Back from the background 45 s later: get-ready (10) and warm-up (30) both ended.
        let changed = state.tick(now: start.addingTimeInterval(45))
        #expect(changed)
        #expect(state.index == 2)
        #expect(state.remaining(at: start.addingTimeInterval(45)) == nil, "reps: no countdown")
        #expect(state.stepStartedAt == start.addingTimeInterval(40), "starts when the last ended")
        let changedLater = state.tick(now: start.addingTimeInterval(500))
        #expect(!changedLater, "reps wait for the person")
    }

    @Test func pauseFreezesTheCountdown() {
        var state = PlayerState(steps: steps, now: start)
        state.pause(now: start.addingTimeInterval(3))
        #expect(state.isPaused)
        let changed = state.tick(now: start.addingTimeInterval(100))
        #expect(!changed)
        #expect(state.remaining(at: start.addingTimeInterval(100)) == 7)
        state.resume(now: start.addingTimeInterval(100))
        #expect(state.remaining(at: start.addingTimeInterval(102)) == 5)
        #expect(state.activeSeconds(at: start.addingTimeInterval(102)) == 5)
    }

    @Test func extendAddsToRest() {
        var state = PlayerState(steps: steps, now: start)
        state.extend(by: 20)
        #expect(state.remaining(at: start) == 30)
    }

    @Test func previousSkipsRests() {
        var state = PlayerState(steps: steps, now: start)
        state.tick(now: start.addingTimeInterval(40))  // on push-up set 1
        state.next(now: start.addingTimeInterval(70))  // rest
        state.next(now: start.addingTimeInterval(80))  // push-up set 2
        #expect(state.index == 4)
        state.previous(now: start.addingTimeInterval(90))
        #expect(state.index == 2)
        state.previous(now: start.addingTimeInterval(91))
        #expect(state.index == 1)
        #expect(state.remaining(at: start.addingTimeInterval(91)) == 30, "restarts the step")
    }

    @Test func finishes() {
        var state = PlayerState(steps: steps, now: start)
        for second in [10.0, 40, 60, 70, 100] {
            state.next(now: start.addingTimeInterval(second))
        }
        #expect(state.isFinished)
        #expect(state.current == nil)
        #expect(state.finishedAt == start.addingTimeInterval(100))
        #expect(state.activeSeconds(at: start.addingTimeInterval(999)) == 100)
        #expect(state.exercisesDone == 2)
        #expect(state.workPosition == 3)
        state.next(now: start.addingTimeInterval(200))
        #expect(state.finishedAt == start.addingTimeInterval(100), "no-op once finished")
    }

    @Test func countdownSecond() {
        var state = PlayerState(steps: steps, now: start)  // 10 s get ready
        #expect(state.countdownSecond(at: start.addingTimeInterval(6.5)) == nil)
        #expect(state.countdownSecond(at: start.addingTimeInterval(7.2)) == 3)
        #expect(state.countdownSecond(at: start.addingTimeInterval(8.0)) == 2)
        #expect(state.countdownSecond(at: start.addingTimeInterval(9.9)) == 1)
        #expect(state.countdownSecond(at: start.addingTimeInterval(10)) == nil)
        state.pause(now: start.addingTimeInterval(8))
        #expect(state.countdownSecond(at: start.addingTimeInterval(8.5)) == nil)
    }

    @Test func recordsOpenHolds() {
        let test: [PlayerStep] = [
            .work(WorkStep(exerciseID: "plank", section: .test, target: .maxHold)),
            .work(WorkStep(exerciseID: "push-up", section: .test, target: .maxReps)),
        ]
        var state = PlayerState(steps: test, now: start)
        state.pause(now: start.addingTimeInterval(20))
        state.resume(now: start.addingTimeInterval(50))
        state.next(now: start.addingTimeInterval(75.6))
        #expect(state.holdSeconds == [0: 45], "pause not counted")
        state.next(now: start.addingTimeInterval(100))
        #expect(state.holdSeconds == [0: 45], "reps are not holds")
    }

    @Test func emptyIsFinished() {
        #expect(PlayerState(steps: [], now: start).isFinished)
    }
}

@Suite("Post-workout nutrition")
struct PostWorkoutNutritionTests {
    @Test func referenceUser() throws {
        let strength = try PostWorkoutNutrition(kind: .strength, weightKg: 69)
        #expect(abs(strength.proteinGrams.lowerBound - 20.7) < 0.001)
        #expect(abs(strength.proteinGrams.upperBound - 27.6) < 0.001)
        #expect(abs(strength.carbGrams.upperBound - 55.2) < 0.001)
        let cardio = try PostWorkoutNutrition(kind: .cardio, weightKg: 69)
        #expect(cardio.carbGrams.upperBound < strength.carbGrams.upperBound)
        #expect(!cardio.mealIdeas.isEmpty)
        #expect(throws: FormulaError.notPositive(field: "weightKg")) {
            try PostWorkoutNutrition(kind: .strength, weightKg: 0)
        }
    }

    @Test func activeKcal() throws {
        let kcal = try BodyFormulas.activeKcal(met: 5, weightKg: 69, minutes: 30)
        #expect(abs(kcal - 181.125) < 0.001)
    }
}

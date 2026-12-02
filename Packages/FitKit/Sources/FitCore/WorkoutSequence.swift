import Foundation

/// What the player needs to know about an exercise. Built by the caller from the catalog,
/// since FitCore does not see `FitContent.Exercise`.
public struct ExerciseTraits: Hashable, Sendable {
    /// Measured in seconds (a hold) rather than counted reps.
    public let timed: Bool
    /// Reps or seconds count per side.
    public let perSide: Bool

    public init(timed: Bool, perSide: Bool) {
        self.timed = timed
        self.perSide = perSide
    }
}

/// One exercise the player shows, with a single concrete target.
public struct WorkStep: Hashable, Sendable {
    public enum Section: String, Hashable, Sendable {
        case warmup, main, finisher, cardio, test, cooldown
    }

    public enum Target: Hashable, Sendable {
        case seconds(Int)
        case reps(Int)
        /// As many good reps as possible; the person taps done.
        case maxReps
        /// Hold as long as possible; a stopwatch counts up.
        case maxHold
    }

    public enum Side: String, Hashable, Sendable {
        case left, right
    }

    /// Library exercise, or nil for a named move without a demo ("Xoay khớp").
    public let exerciseID: String?
    /// Name for a move that is not in the library.
    public let name: String?
    public let section: Section
    public let target: Target
    /// Timed per-side holds are split into one step per side.
    public let side: Side?
    /// Rep targets count per side ("× 10 mỗi bên").
    public let repsPerSide: Bool
    /// 1-based set (or round) number and how many there are.
    public let set: Int
    public let setCount: Int
    public let note: String?

    public init(
        exerciseID: String?, name: String? = nil, section: Section, target: Target,
        side: Side? = nil, repsPerSide: Bool = false, set: Int = 1, setCount: Int = 1,
        note: String? = nil
    ) {
        self.exerciseID = exerciseID
        self.name = name
        self.section = section
        self.target = target
        self.side = side
        self.repsPerSide = repsPerSide
        self.set = set
        self.setCount = setCount
        self.note = note
    }

    /// Fixed length in seconds, or nil when the person ends the step.
    public var seconds: Int? {
        if case .seconds(let s) = target { return s }
        return nil
    }
}

/// A countdown between work steps.
public struct RestStep: Hashable, Sendable {
    public let seconds: Int
    /// The countdown before the very first exercise ("Chuẩn bị"), not a rest.
    public let getReady: Bool

    public init(seconds: Int, getReady: Bool = false) {
        self.seconds = seconds
        self.getReady = getReady
    }
}

public enum PlayerStep: Hashable, Sendable {
    case work(WorkStep)
    case rest(RestStep)

    /// Countdown length, or nil for a step the person ends.
    public var seconds: Int? {
        switch self {
        case .work(let work): work.seconds
        case .rest(let rest): rest.seconds
        }
    }

    public var work: WorkStep? {
        if case .work(let work) = self { return work }
        return nil
    }
}

/// Turns a `WorkoutOutline` into the ordered steps the Workout Player walks through:
/// get ready → warm-up (back to back) → main part (straight sets, rest after each set)
/// → cool-down. Pure.
public enum WorkoutSequence {
    /// Countdown before the first exercise.
    public static let getReadySeconds = 10
    /// Rest between warm-up and main part, and between main part and cool-down.
    public static let sectionRestSeconds = 30
    /// Rough seconds per rep, for time estimates only.
    public static let secondsPerRep = 3

    /// - Parameters:
    ///   - traits: how each library exercise is measured; an exercise without traits is
    ///     treated as counted reps, not per side.
    public static func steps(
        for outline: WorkoutOutline, planned: PlannedWorkout, program: ProgramDefinition,
        traits: (String) -> ExerciseTraits?
    ) -> [PlayerStep] {
        let phase = program.phase(id: planned.phaseID)
        var steps: [PlayerStep] = [.rest(RestStep(seconds: getReadySeconds, getReady: true))]

        steps += routine(outline.warmup, section: .warmup, traits: traits)
        let main = mainSteps(outline.main, planned: planned, phase: phase, traits: traits)
        if !main.isEmpty {
            if steps.last?.work != nil {
                steps.append(.rest(RestStep(seconds: sectionRestSeconds)))
            }
            steps += main
        }
        let cooldown = routine(outline.cooldown, section: .cooldown, traits: traits)
        if !cooldown.isEmpty {
            if steps.last?.work != nil {
                steps.append(.rest(RestStep(seconds: sectionRestSeconds)))
            }
            steps += cooldown
        }
        while case .rest = steps.last { steps.removeLast() }
        return steps
    }

    /// Hold targets are rounded to this many seconds ("25 giây", not "23 giây").
    public static let holdStepSeconds = 5

    /// The single value used from `range` in `week`: the bottom in the phase's first week,
    /// rising evenly to the top in its last week, rounded to a multiple of `step`
    /// (kept inside the range).
    public static func target(
        in range: ProgramDefinition.Range, week: Int, phase: ProgramDefinition.Phase?,
        step: Int = 1
    ) -> Int {
        let r = range.closed
        guard let phase, r.lowerBound != r.upperBound, phase.toWeek > phase.fromWeek else {
            return r.lowerBound
        }
        let progress =
            Double(min(max(week, phase.fromWeek), phase.toWeek) - phase.fromWeek)
            / Double(phase.toWeek - phase.fromWeek)
        let raw = Double(r.lowerBound) + Double(r.upperBound - r.lowerBound) * progress
        let unit = Double(max(1, step))
        return min(max(Int((raw / unit).rounded() * unit), r.lowerBound), r.upperBound)
    }

    /// Estimated length in seconds: timed steps and rests as set, reps at `secondsPerRep`,
    /// open-ended test items at 60 seconds.
    public static func estimatedSeconds(_ steps: [PlayerStep]) -> Int {
        steps.reduce(0) { total, step in
            switch step {
            case .rest(let rest): return total + rest.seconds
            case .work(let work):
                switch work.target {
                case .seconds(let s): return total + s
                case .reps(let n): return total + n * secondsPerRep * (work.repsPerSide ? 2 : 1)
                case .maxReps, .maxHold: return total + 60
                }
            }
        }
    }

    // MARK: Parts

    private static func routine(
        _ routine: ProgramDefinition.Routine, section: WorkStep.Section,
        traits: (String) -> ExerciseTraits?
    ) -> [PlayerStep] {
        routine.items.flatMap { item -> [PlayerStep] in
            let perSide = item.exercise.flatMap(traits)?.perSide ?? false
            // Warm-up items are timed in total, so a per-side move is split in half.
            if perSide, let id = item.exercise {
                let half = max(1, item.seconds / 2)
                return [WorkStep.Side.left, .right].map {
                    .work(
                        WorkStep(
                            exerciseID: id, section: section, target: .seconds(half), side: $0,
                            note: item.note))
                }
            }
            return [
                .work(
                    WorkStep(
                        exerciseID: item.exercise, name: item.name, section: section,
                        target: .seconds(item.seconds), note: item.note))
            ]
        }
    }

    private static func mainSteps(
        _ main: WorkoutOutline.Main, planned: PlannedWorkout, phase: ProgramDefinition.Phase?,
        traits: (String) -> ExerciseTraits?
    ) -> [PlayerStep] {
        switch main {
        case .strength(let exercises, let finisher):
            var steps: [PlayerStep] = []
            for exercise in exercises {
                let trait =
                    traits(exercise.exerciseID) ?? ExerciseTraits(timed: false, perSide: false)
                let rest = exercise.restSeconds.closed.lowerBound
                for set in 1...max(1, exercise.sets) {
                    if trait.timed {
                        let seconds = target(
                            in: exercise.holdSeconds, week: planned.week, phase: phase,
                            step: holdStepSeconds)
                        let sides: [WorkStep.Side?] = trait.perSide ? [.left, .right] : [nil]
                        for side in sides {
                            steps.append(
                                .work(
                                    WorkStep(
                                        exerciseID: exercise.exerciseID, section: .main,
                                        target: .seconds(seconds), side: side, set: set,
                                        setCount: exercise.sets)))
                        }
                    } else {
                        let reps = target(in: exercise.reps, week: planned.week, phase: phase)
                        steps.append(
                            .work(
                                WorkStep(
                                    exerciseID: exercise.exerciseID, section: .main,
                                    target: .reps(reps), repsPerSide: trait.perSide, set: set,
                                    setCount: exercise.sets)))
                    }
                    steps.append(.rest(RestStep(seconds: rest)))
                }
            }
            if let finisher {
                let rounds = finisher.rounds.closed.lowerBound
                for round in 1...max(1, rounds) {
                    for id in finisher.exercises {
                        steps.append(
                            .work(
                                WorkStep(
                                    exerciseID: id, section: .finisher,
                                    target: .seconds(finisher.workSeconds), set: round,
                                    setCount: rounds)))
                    }
                    steps.append(.rest(RestStep(seconds: finisher.restSecondsAfterRound)))
                }
            }
            if case .rest = steps.last { steps.removeLast() }
            return steps

        case .cardio(let cardio, let minutes):
            let total = max(1, minutes) * 60
            // Prefer the at-home circuit the player can lead; else the first option (a walk).
            if let circuit = cardio.options.first(where: {
                !$0.exercises.isEmpty && ($0.workSeconds ?? 0) > 0
            }), let work = circuit.workSeconds {
                let rounds = max(1, total / (work * circuit.exercises.count))
                return (1...rounds).flatMap { round in
                    circuit.exercises.map {
                        .work(
                            WorkStep(
                                exerciseID: $0, section: .cardio, target: .seconds(work),
                                set: round, setCount: rounds, note: circuit.note))
                    }
                }
            }
            guard let option = cardio.options.first else { return [] }
            return [
                .work(
                    WorkStep(
                        exerciseID: nil, name: option.name, section: .cardio,
                        target: .seconds(total), note: cardio.talkTest))
            ]

        case .test(let test):
            var steps: [PlayerStep] = []
            for item in test.items {
                let target: WorkStep.Target =
                    switch item.metric {
                    case .maxReps: .maxReps
                    case .repsIn60Seconds: .seconds(60)
                    case .maxHoldSeconds: .maxHold
                    }
                steps.append(
                    .work(
                        WorkStep(
                            exerciseID: item.exercise, section: .test, target: target,
                            note: item.note)))
                steps.append(.rest(RestStep(seconds: test.restSecondsBetween)))
            }
            if case .rest = steps.last { steps.removeLast() }
            return steps
        }
    }
}

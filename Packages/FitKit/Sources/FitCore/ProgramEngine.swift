import Foundation

public enum ProgramError: Error, Equatable, Sendable {
    case missingLayout(daysPerWeek: Int)
    case unknownTemplate(String)
    case unknownPhase(String)
    case unknownWeek(Int)
    case unsupportedSessionLength(minutes: Int)
}

/// One session on the calendar. What to do in it comes from `ProgramEngine.outline`.
public struct PlannedWorkout: Hashable, Sendable {
    /// Start of the training day in the calendar used to build the schedule.
    public let date: Date
    /// Program week, 1-based. Week 1 is the 7 days starting on the start date.
    public let week: Int
    /// 1-based position within the program week.
    public let sessionInWeek: Int
    public let phaseID: String
    public let templateID: String
    public let deload: Bool
    /// Non-nil: this session is the test, not the template's workout.
    public let test: ProgramDefinition.TestKind?

    public init(
        date: Date, week: Int, sessionInWeek: Int, phaseID: String, templateID: String,
        deload: Bool, test: ProgramDefinition.TestKind?
    ) {
        self.date = date
        self.week = week
        self.sessionInWeek = sessionInWeek
        self.phaseID = phaseID
        self.templateID = templateID
        self.deload = deload
        self.test = test
    }
}

/// One exercise picked for a slot, with this session's targets.
public struct PlannedExercise: Hashable, Sendable {
    public let slotID: String
    public let exerciseID: String
    public let accessory: Bool
    public let sets: Int
    /// Used when the exercise is measured in reps.
    public let reps: ProgramDefinition.Range
    /// Used when the exercise is measured in time.
    public let holdSeconds: ProgramDefinition.Range
    public let restSeconds: ProgramDefinition.Range
}

/// What a planned session contains, before history-based progression is applied.
public struct WorkoutOutline: Hashable, Sendable {
    public enum Main: Hashable, Sendable {
        case strength(exercises: [PlannedExercise], finisher: ProgramDefinition.Finisher?)
        case cardio(ProgramDefinition.Cardio, minutes: Int)
        case test(ProgramDefinition.Test)
    }

    public let warmup: ProgramDefinition.Routine
    public let main: Main
    public let cooldown: ProgramDefinition.Routine
    /// Deload weeks: percent of last week's load. nil otherwise.
    public let loadPercent: Int?
}

/// Turns a `ProgramDefinition` into dated sessions and session outlines.
/// Pure: dates and calendar come from the caller.
public struct ProgramEngine: Sendable {
    public init() {}

    /// Every session of the program. Week N covers the 7 days starting `startDate + 7·(N−1)`;
    /// the user's training days in that window get the layout's templates in date order, so
    /// starting mid-week never loses a session. In weeks with a test, the last session is the test.
    public func schedule(
        program: ProgramDefinition, preferences: TrainingPreferences, startDate: Date,
        calendar: Calendar
    ) throws -> [PlannedWorkout] {
        try preferences.validate()
        guard let layout = program.layout(daysPerWeek: preferences.daysPerWeek),
            layout.templates.count == preferences.weekdays.count
        else { throw ProgramError.missingLayout(daysPerWeek: preferences.daysPerWeek) }
        for id in layout.templates where program.template(id: id) == nil {
            throw ProgramError.unknownTemplate(id)
        }

        let start = calendar.startOfDay(for: startDate)
        var plan: [PlannedWorkout] = []
        for week in program.schedule.sorted(by: { $0.week < $1.week }) {
            guard program.phase(id: week.phase) != nil else {
                throw ProgramError.unknownPhase(week.phase)
            }
            let days = (0..<7).compactMap { offset -> Date? in
                calendar.date(byAdding: .day, value: (week.week - 1) * 7 + offset, to: start)
                    .map { calendar.startOfDay(for: $0) }
            }
            .filter { preferences.weekdays.contains(calendar.component(.weekday, from: $0)) }

            for (index, day) in days.enumerated() {
                plan.append(
                    PlannedWorkout(
                        date: day, week: week.week, sessionInWeek: index + 1, phaseID: week.phase,
                        templateID: layout.templates[index], deload: week.kind == .deload,
                        test: index == days.count - 1 ? week.test : nil))
            }
        }
        return plan
    }

    /// The session's content for a given length. `canDo` says whether the user can do an
    /// exercise (it is in the catalog and they own its equipment); each slot takes its first
    /// option that passes, and a slot with none is left out.
    ///
    /// Sets: main slots use the session length's `mainSets`, accessories the phase minimum.
    /// Deload weeks pin sets, reps and rest to the program's deload picks.
    public func outline(
        for planned: PlannedWorkout, program: ProgramDefinition, sessionMinutes: Int,
        canDo: (String) -> Bool
    ) throws -> WorkoutOutline {
        guard let template = program.template(id: planned.templateID) else {
            throw ProgramError.unknownTemplate(planned.templateID)
        }
        guard let phase = program.phase(id: planned.phaseID) else {
            throw ProgramError.unknownPhase(planned.phaseID)
        }
        guard let length = program.sessionLength(minutes: sessionMinutes) else {
            throw ProgramError.unsupportedSessionLength(minutes: sessionMinutes)
        }
        let deload = planned.deload ? program.deload : nil
        let loadPercent = deload?.loadPercent

        if planned.test != nil {
            return WorkoutOutline(
                warmup: template.warmup, main: .test(program.test), cooldown: template.cooldown,
                loadPercent: nil)
        }

        switch template.kind {
        case .cardio:
            let minutes = sessionMinutes - template.warmup.minutes - template.cooldown.minutes
            let cardio = template.cardio.map { cardio in
                ProgramDefinition.Cardio(
                    heartRatePercentMax: cardio.heartRatePercentMax, talkTest: cardio.talkTest,
                    options: cardio.options.filter { $0.exercises.allSatisfy(canDo) })
            }
            guard let cardio else { throw ProgramError.unknownTemplate(template.id) }
            return WorkoutOutline(
                warmup: template.warmup, main: .cardio(cardio, minutes: minutes),
                cooldown: template.cooldown, loadPercent: nil)

        case .strength:
            let exercises = (template.slots ?? [])
                .filter { length.accessories || !$0.accessory }
                .compactMap { slot -> PlannedExercise? in
                    guard let id = slot.options[phase.id]?.first(where: canDo) else { return nil }
                    let sets =
                        deload.map { phase.sets.value($0.sets) }
                        ?? phase.sets.value(slot.accessory ? .min : length.mainSets)
                    return PlannedExercise(
                        slotID: slot.id, exerciseID: id, accessory: slot.accessory, sets: sets,
                        reps: deload.map { phase.reps.pinned($0.reps) } ?? phase.reps,
                        holdSeconds: deload.map { phase.holdSeconds.pinned($0.reps) }
                            ?? phase.holdSeconds,
                        restSeconds: deload.map { phase.restSeconds.pinned($0.rest) }
                            ?? phase.restSeconds)
                }
            let finisher = phase.finisher.flatMap { finisher -> ProgramDefinition.Finisher? in
                guard finisher.templates.contains(template.id), length.finisher,
                    deload?.finisher ?? true, finisher.exercises.allSatisfy(canDo)
                else { return nil }
                return finisher
            }
            return WorkoutOutline(
                warmup: template.warmup, main: .strength(exercises: exercises, finisher: finisher),
                cooldown: template.cooldown, loadPercent: loadPercent)
        }
    }
}

extension WorkoutOutline {
    /// Exercises in the main part, as shown on a workout card: strength slots (finisher not
    /// counted), test items, or 1 for a cardio block.
    public var exerciseCount: Int {
        switch main {
        case .strength(let exercises, _): exercises.count
        case .cardio: 1
        case .test(let test): test.items.count
        }
    }
}

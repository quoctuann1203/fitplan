import Foundation

/// A multi-week program as authored in `content/programs/<id>.json`
/// (see `content/schema/program.schema.json`). `ProgramEngine` turns it into a calendar.
public struct ProgramDefinition: Codable, Hashable, Sendable, Identifiable {
    /// Closed integer range `min...max`.
    public struct Range: Codable, Hashable, Sendable {
        public let min: Int
        public let max: Int

        public init(min: Int, max: Int) {
            self.min = min
            self.max = max
        }

        public func value(_ pick: Pick) -> Int { pick == .min ? min : max }
        /// The single-value range at `pick`.
        public func pinned(_ pick: Pick) -> Range {
            let v = value(pick)
            return Range(min: v, max: v)
        }
    }

    /// Which end of a phase range to use.
    public enum Pick: String, Codable, Hashable, Sendable {
        case min, max
    }

    public enum Progression: String, Codable, Hashable, Sendable {
        /// All sets at the top of the rep range → next session goes heavier or harder, back to the bottom.
        case double
    }

    public struct SessionLength: Codable, Hashable, Sendable {
        public let minutes: Int
        public let mainSets: Pick
        /// false: accessory slots are dropped.
        public let accessories: Bool
        /// false: the phase finisher is dropped.
        public let finisher: Bool
    }

    public enum Load: String, Codable, Hashable, Sendable {
        case bodyweight, dumbbell
    }

    public struct Finisher: Codable, Hashable, Sendable {
        public let name: String
        public let minutes: Range
        public let rounds: Range
        public let workSeconds: Int
        public let restSecondsAfterRound: Int
        public let exercises: [String]
        public let note: String
        /// Template ids the finisher is added to.
        public let templates: [String]
    }

    public struct Phase: Codable, Hashable, Sendable, Identifiable {
        public let id: String
        public let name: String
        public let fromWeek: Int
        public let toWeek: Int
        public let load: Load
        public let sets: Range
        /// For exercises measured in reps.
        public let reps: Range
        /// For exercises measured in time.
        public let holdSeconds: Range
        public let restSeconds: Range
        public let finisher: Finisher?

        public var weeks: ClosedRange<Int> { fromWeek...toWeek }
    }

    public enum WeekKind: String, Codable, Hashable, Sendable {
        case normal, deload
    }

    public enum TestKind: String, Codable, Hashable, Sendable {
        case checkpoint, final
    }

    public struct Week: Codable, Hashable, Sendable {
        public let week: Int
        public let phase: String
        public let kind: WeekKind
        /// The week's last session is replaced by this test.
        public let test: TestKind?
    }

    public struct Deload: Codable, Hashable, Sendable {
        public let sets: Pick
        public let reps: Pick
        public let rest: Pick
        /// Percent of the previous week's load.
        public let loadPercent: Int
        public let finisher: Bool
        public let note: String
    }

    public struct Test: Codable, Hashable, Sendable {
        public enum Metric: String, Codable, Hashable, Sendable {
            case maxReps, repsIn60Seconds, maxHoldSeconds
        }

        public enum Measurement: String, Codable, Hashable, Sendable {
            case weight, waist, neck
        }

        public struct Item: Codable, Hashable, Sendable {
            public let exercise: String
            public let metric: Metric
            public let note: String
        }

        public let replaces: String
        public let items: [Item]
        public let restSecondsBetween: Int
        public let measurements: [Measurement]
    }

    /// Warm-up or cool-down: timed items, either a library exercise or a named move.
    public struct Routine: Codable, Hashable, Sendable {
        public struct Item: Codable, Hashable, Sendable {
            public let exercise: String?
            public let name: String?
            public let seconds: Int
            public let note: String?
        }

        public let minutes: Int
        public let items: [Item]
    }

    public struct Slot: Codable, Hashable, Sendable, Identifiable {
        public let id: String
        /// Dropped when the session length has `accessories == false`.
        public let accessory: Bool
        /// Phase id → exercise ids in priority order; the first one the user can do wins.
        public let options: [String: [String]]
    }

    public struct Cardio: Codable, Hashable, Sendable {
        public struct Option: Codable, Hashable, Sendable {
            public let name: String
            public let exercises: [String]
            public let workSeconds: Int?
            public let note: String?
        }

        public let heartRatePercentMax: Range
        public let talkTest: String
        public let options: [Option]
    }

    public struct Template: Codable, Hashable, Sendable, Identifiable {
        public enum Kind: String, Codable, Hashable, Sendable {
            case strength, cardio
        }

        public let id: String
        public let name: String
        public let kind: Kind
        public let focus: String
        public let warmup: Routine
        public let cooldown: Routine
        /// Strength templates only.
        public let slots: [Slot]?
        /// Cardio templates only.
        public let cardio: Cardio?
    }

    public struct WeeklyLayout: Codable, Hashable, Sendable {
        public let daysPerWeek: Int
        /// Template ids in session order, assigned to the user's training days in date order.
        public let templates: [String]
    }

    public let id: String
    public let name: String
    public let summary: String
    public let weeks: Int
    public let progression: Progression
    public let sessionLengths: [SessionLength]
    public let phases: [Phase]
    public let schedule: [Week]
    public let deload: Deload
    public let test: Test
    public let templates: [Template]
    public let weeklyLayouts: [WeeklyLayout]

    public func phase(id: String) -> Phase? { phases.first { $0.id == id } }
    public func template(id: String) -> Template? { templates.first { $0.id == id } }
    public func week(_ number: Int) -> Week? { schedule.first { $0.week == number } }
    public func layout(daysPerWeek: Int) -> WeeklyLayout? {
        weeklyLayouts.first { $0.daysPerWeek == daysPerWeek }
    }
    public func sessionLength(minutes: Int) -> SessionLength? {
        sessionLengths.first { $0.minutes == minutes }
    }

    /// Every exercise id the program references (slots, routines, finishers, cardio, tests).
    public var exerciseIDs: Set<String> {
        var ids = Set(test.items.map(\.exercise))
        for phase in phases { ids.formUnion(phase.finisher?.exercises ?? []) }
        for template in templates {
            for item in template.warmup.items + template.cooldown.items {
                if let id = item.exercise { ids.insert(id) }
            }
            for slot in template.slots ?? [] { ids.formUnion(slot.options.values.joined()) }
            for option in template.cardio?.options ?? [] { ids.formUnion(option.exercises) }
        }
        return ids
    }
}

extension ProgramDefinition.Range {
    /// `min...max` as a Swift range (ends swapped if authored backwards).
    public var closed: ClosedRange<Int> { Swift.min(min, max)...Swift.max(min, max) }
}

extension ProgramDefinition {
    /// Name shown for a session: the template name, or the test it was replaced by.
    public func title(for planned: PlannedWorkout) -> String {
        switch planned.test {
        case .checkpoint: "Kiểm tra thể lực"
        case .final: "Kiểm tra cuối chương trình"
        case nil: template(id: planned.templateID)?.name ?? planned.templateID
        }
    }
}

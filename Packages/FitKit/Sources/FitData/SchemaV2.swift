import FitCore
import Foundation
import SwiftData

/// Lifecycle of one run through a program.
public enum EnrollmentStatus: String, Sendable, Codable, CaseIterable {
    case active
    case completed
    /// Replaced by a new enrollment before the end.
    case abandoned
}

/// What happened to a scheduled session.
public enum WorkoutStatus: String, Sendable, Codable, CaseIterable {
    case planned
    case completed
    case skipped
}

/// Adds the program calendar. `UserProfile`, `Measurement` and `FitnessTest` are unchanged and
/// shared with `SchemaV1` (`FitnessTest` here is the V1 shape; V3 changes it). Never edit after release: add `SchemaV3` plus a migration stage.
public enum SchemaV2: VersionedSchema {
    public static let versionIdentifier = Schema.Version(2, 0, 0)

    public static var models: [any PersistentModel.Type] {
        [
            SchemaV1.UserProfile.self, SchemaV1.Measurement.self, SchemaV1.FitnessTest.self,
            Enrollment.self, ScheduledWorkout.self,
        ]
    }

    /// One run through a program, with every session laid out by `ProgramEngine.schedule`.
    @Model
    public final class Enrollment {
        public var id: UUID
        public var programID: String
        /// Day 1 of week 1 (start of day).
        public var startDate: Date
        public var createdAt: Date
        public var statusRaw: String
        public var endedAt: Date?
        /// Training days the schedule was built with (`Calendar` weekday numbers, sorted).
        public var weekdays: [Int]
        @Relationship(deleteRule: .cascade, inverse: \ScheduledWorkout.enrollment)
        public var workouts: [ScheduledWorkout] = []

        public var status: EnrollmentStatus {
            get { EnrollmentStatus(rawValue: statusRaw) ?? .active }
            set { statusRaw = newValue.rawValue }
        }

        /// Workouts in date order.
        public var sortedWorkouts: [ScheduledWorkout] {
            workouts.sorted { ($0.date, $0.sessionInWeek) < ($1.date, $1.sessionInWeek) }
        }

        public init(
            id: UUID = UUID(), programID: String, startDate: Date, createdAt: Date,
            weekdays: [Int], status: EnrollmentStatus = .active
        ) {
            self.id = id
            self.programID = programID
            self.startDate = startDate
            self.createdAt = createdAt
            self.statusRaw = status.rawValue
            self.weekdays = weekdays.sorted()
        }
    }

    /// One dated session of an enrollment. Mirrors `FitCore.PlannedWorkout` plus its status.
    @Model
    public final class ScheduledWorkout {
        public var id: UUID
        /// Start of the training day; moves when the session is rescheduled.
        public var date: Date
        /// The day `ProgramEngine.schedule` first gave it.
        public var originalDate: Date
        public var week: Int
        public var sessionInWeek: Int
        public var phaseID: String
        public var templateID: String
        public var deload: Bool
        /// `ProgramDefinition.TestKind` raw value; nil for a normal session.
        public var testRaw: String?
        public var statusRaw: String
        public var completedAt: Date?
        public var enrollment: Enrollment?

        public var status: WorkoutStatus {
            get { WorkoutStatus(rawValue: statusRaw) ?? .planned }
            set { statusRaw = newValue.rawValue }
        }

        public var test: ProgramDefinition.TestKind? {
            get { testRaw.flatMap(ProgramDefinition.TestKind.init(rawValue:)) }
            set { testRaw = newValue?.rawValue }
        }

        /// Back to the engine's value type, for `ProgramEngine.outline`.
        public var planned: PlannedWorkout {
            PlannedWorkout(
                date: date, week: week, sessionInWeek: sessionInWeek, phaseID: phaseID,
                templateID: templateID, deload: deload, test: test)
        }

        public init(id: UUID = UUID(), planned: PlannedWorkout) {
            self.id = id
            self.date = planned.date
            self.originalDate = planned.date
            self.week = planned.week
            self.sessionInWeek = planned.sessionInWeek
            self.phaseID = planned.phaseID
            self.templateID = planned.templateID
            self.deload = planned.deload
            self.testRaw = planned.test?.rawValue
            self.statusRaw = WorkoutStatus.planned.rawValue
        }
    }
}

public typealias Enrollment = SchemaV2.Enrollment
public typealias ScheduledWorkout = SchemaV2.ScheduledWorkout

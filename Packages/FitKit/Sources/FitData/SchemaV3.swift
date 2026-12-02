import Foundation
import SwiftData

/// Adds the inverted table row to `FitnessTest` (the program's fourth test item). Every other
/// model is unchanged and shared with `SchemaV2`. Never edit after release: add `SchemaV4`
/// plus a migration stage.
public enum SchemaV3: VersionedSchema {
    public static let versionIdentifier = Schema.Version(3, 0, 0)

    public static var models: [any PersistentModel.Type] {
        [
            SchemaV1.UserProfile.self, SchemaV1.Measurement.self, FitnessTest.self,
            SchemaV2.Enrollment.self, SchemaV2.ScheduledWorkout.self,
        ]
    }

    /// Home fitness test: max push-ups, squats in 60 s, longest plank hold, max table rows.
    @Model
    public final class FitnessTest {
        public var id: UUID
        public var date: Date
        public var kindRaw: String
        public var pushUps: Int
        public var squatsIn60s: Int
        public var plankSeconds: Int
        /// Max inverted table rows; nil for tests saved before V3 or when skipped.
        public var tableRows: Int?
        public var note: String?

        public var kind: MeasurementKind {
            get { MeasurementKind(rawValue: kindRaw) ?? .weekly }
            set { kindRaw = newValue.rawValue }
        }

        public init(
            id: UUID = UUID(),
            date: Date,
            kind: MeasurementKind,
            pushUps: Int,
            squatsIn60s: Int,
            plankSeconds: Int,
            tableRows: Int? = nil,
            note: String? = nil
        ) {
            self.id = id
            self.date = date
            self.kindRaw = kind.rawValue
            self.pushUps = pushUps
            self.squatsIn60s = squatsIn60s
            self.plankSeconds = plankSeconds
            self.tableRows = tableRows
            self.note = note
        }
    }
}

public typealias FitnessTest = SchemaV3.FitnessTest

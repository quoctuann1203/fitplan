import Foundation
import SwiftData

/// Ordered list of schema versions. Add the next `SchemaVn` and a `MigrationStage` when the
/// schema changes.
public enum FitMigrationPlan: SchemaMigrationPlan {
    public static var schemas: [any VersionedSchema.Type] {
        [SchemaV1.self, SchemaV2.self, SchemaV3.self]
    }

    public static var stages: [MigrationStage] {
        [v1ToV2, v2ToV3]
    }

    /// V2 only adds `Enrollment` and `ScheduledWorkout`; existing rows are kept as they are.
    static let v1ToV2 = MigrationStage.lightweight(
        fromVersion: SchemaV1.self, toVersion: SchemaV2.self)

    /// V3 adds the optional `FitnessTest.tableRows`; existing tests get nil.
    static let v2ToV3 = MigrationStage.lightweight(
        fromVersion: SchemaV2.self, toVersion: SchemaV3.self)
}

/// The schema the app runs on.
public typealias CurrentSchema = SchemaV3

/// Builds the app's `ModelContainer` on the current schema with the migration plan applied.
/// `url` overrides the default store location (tests).
public func makeContainer(inMemory: Bool = false, url: URL? = nil) throws -> ModelContainer {
    let schema = Schema(versionedSchema: CurrentSchema.self)
    let configuration =
        if let url {
            ModelConfiguration(schema: schema, url: url)
        } else {
            ModelConfiguration(schema: schema, isStoredInMemoryOnly: inMemory)
        }
    return try ModelContainer(
        for: schema, migrationPlan: FitMigrationPlan.self, configurations: [configuration])
}

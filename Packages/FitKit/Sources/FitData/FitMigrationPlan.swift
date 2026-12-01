import SwiftData

/// Ordered list of schema versions. Add `SchemaV2` and a `MigrationStage` when the schema changes.
public enum FitMigrationPlan: SchemaMigrationPlan {
    public static var schemas: [any VersionedSchema.Type] {
        [SchemaV1.self]
    }

    public static var stages: [MigrationStage] {
        []
    }
}

/// Builds the app's `ModelContainer` on the current schema with the migration plan applied.
public func makeContainer(inMemory: Bool = false) throws -> ModelContainer {
    let schema = Schema(versionedSchema: SchemaV1.self)
    let configuration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: inMemory)
    return try ModelContainer(
        for: schema, migrationPlan: FitMigrationPlan.self, configurations: [configuration])
}

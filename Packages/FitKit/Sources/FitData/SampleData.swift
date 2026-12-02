import FitCore
import Foundation
import SwiftData

/// Sample data for SwiftUI previews: the reference user (male, 26 y in 2026, 168 cm, 69 kg,
/// waist 84, neck 37).
public enum SampleData {
    /// Fills `context` with a profile, a baseline measurement and a baseline fitness test.
    @MainActor
    public static func insert(into context: ModelContext, now: Date = .now) throws {
        let profile = try ProfileRepository(context: context).save(
            ProfileInput(sex: .male, birthYear: 2000, heightCm: 168), programStartDate: now,
            now: now)
        let measurements = MeasurementRepository(context: context)
        try measurements.addMeasurement(
            kind: .baseline, date: now, weightKg: 69, waistCm: 84, neckCm: 37, profile: profile)
        try measurements.addFitnessTest(
            kind: .baseline, date: now, pushUps: 15, squatsIn60s: 35, plankSeconds: 45)
    }

    /// In-memory container pre-filled with `insert(into:now:)`. For previews only.
    @MainActor
    public static func makePreviewContainer() -> ModelContainer {
        do {
            let container = try makeContainer(inMemory: true)
            try insert(into: container.mainContext)
            return container
        } catch {
            fatalError("Could not build preview container: \(error)")
        }
    }
}

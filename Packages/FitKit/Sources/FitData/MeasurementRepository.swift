import FitCore
import Foundation
import SwiftData

/// Reads and writes body measurements and fitness tests.
@MainActor
public final class MeasurementRepository {
    private let context: ModelContext

    public init(context: ModelContext) {
        self.context = context
    }

    // MARK: Body measurements

    /// Records a measurement, computing and storing body-fat % at this moment.
    ///
    /// Throws `FormulaError` if the inputs are invalid for the profile.
    @discardableResult
    public func addMeasurement(
        kind: MeasurementKind,
        date: Date,
        weightKg: Double,
        waistCm: Double,
        neckCm: Double,
        hipCm: Double? = nil,
        note: String? = nil,
        profile: UserProfile
    ) throws -> BodyMeasurement {
        _ = try BodyFormulas.bmi(weightKg: weightKg, heightCm: profile.heightCm)
        let bodyFat = try BodyFormulas.bodyFatNavy(
            sex: profile.sex, waistCm: waistCm, neckCm: neckCm, hipCm: hipCm,
            heightCm: profile.heightCm)

        let measurement = BodyMeasurement(
            date: date, kind: kind, weightKg: weightKg, waistCm: waistCm, neckCm: neckCm,
            hipCm: hipCm, bodyFatPercent: bodyFat, note: note)
        context.insert(measurement)
        try context.save()
        return measurement
    }

    /// All measurements, oldest first.
    public func measurements() throws -> [BodyMeasurement] {
        try context.fetch(FetchDescriptor<BodyMeasurement>(sortBy: [SortDescriptor(\.date)]))
    }

    /// Most recent measurement, optionally of one kind.
    public func latestMeasurement(kind: MeasurementKind? = nil) throws -> BodyMeasurement? {
        var descriptor = FetchDescriptor<BodyMeasurement>(
            sortBy: [SortDescriptor(\.date, order: .reverse)])
        if let raw = kind?.rawValue {
            descriptor.predicate = #Predicate { $0.kindRaw == raw }
        }
        descriptor.fetchLimit = 1
        return try context.fetch(descriptor).first
    }

    /// The first baseline measurement, if taken.
    public func baselineMeasurement() throws -> BodyMeasurement? {
        let raw = MeasurementKind.baseline.rawValue
        var descriptor = FetchDescriptor<BodyMeasurement>(
            predicate: #Predicate { $0.kindRaw == raw }, sortBy: [SortDescriptor(\.date)])
        descriptor.fetchLimit = 1
        return try context.fetch(descriptor).first
    }

    public func delete(_ measurement: BodyMeasurement) throws {
        context.delete(measurement)
        try context.save()
    }

    // MARK: Fitness tests

    @discardableResult
    public func addFitnessTest(
        kind: MeasurementKind,
        date: Date,
        pushUps: Int,
        squatsIn60s: Int,
        plankSeconds: Int,
        tableRows: Int? = nil,
        note: String? = nil
    ) throws -> FitnessTest {
        guard pushUps >= 0 else { throw FormulaError.outOfRange(field: "pushUps") }
        guard squatsIn60s >= 0 else { throw FormulaError.outOfRange(field: "squatsIn60s") }
        guard plankSeconds >= 0 else { throw FormulaError.outOfRange(field: "plankSeconds") }
        if let tableRows, tableRows < 0 { throw FormulaError.outOfRange(field: "tableRows") }

        let test = FitnessTest(
            date: date, kind: kind, pushUps: pushUps, squatsIn60s: squatsIn60s,
            plankSeconds: plankSeconds, tableRows: tableRows, note: note)
        context.insert(test)
        try context.save()
        return test
    }

    /// All fitness tests, oldest first.
    public func fitnessTests() throws -> [FitnessTest] {
        try context.fetch(FetchDescriptor<FitnessTest>(sortBy: [SortDescriptor(\.date)]))
    }
}

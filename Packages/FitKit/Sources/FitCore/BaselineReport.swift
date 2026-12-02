import Foundation

/// Everything the "Hồ sơ xuất phát" screen shows, computed from one set of measurements.
public struct BaselineReport: Sendable, Equatable {
    public var bmi: Double
    public var bmiCategory: BMICategoryAsian
    public var waistToHeight: Double
    /// Body-fat % (US Navy).
    public var bodyFatPercent: Double
    public var bmr: Double
    public var tdee: Double
    public var calorieTarget: ClosedRange<Double>
    public var proteinTarget: ClosedRange<Double>
    /// Waist target after 12 weeks: current waist minus 4–6 cm.
    public var waistGoalCm: ClosedRange<Double>

    /// Waist reduction aimed for over the 12-week program.
    public static let waistReductionCm: ClosedRange<Double> = 4...6
    /// WHtR at or above this is flagged as a health warning.
    public static let waistToHeightWarning = 0.5

    public var isWaistToHeightHigh: Bool { waistToHeight >= Self.waistToHeightWarning }

    public init(metrics: BodyMetrics) throws(FormulaError) {
        bmi = try metrics.bmi()
        bmiCategory = try BodyFormulas.bmiCategoryAsian(bmi)
        waistToHeight = try metrics.waistToHeight()
        bodyFatPercent = try metrics.bodyFatNavy()
        bmr = try metrics.bmrMifflin()
        tdee = try BodyFormulas.tdee(bmr: bmr)
        calorieTarget = try BodyFormulas.calorieTarget(tdee: tdee)
        proteinTarget = try BodyFormulas.proteinTarget(weightKg: metrics.weightKg)
        let reduction = Self.waistReductionCm
        waistGoalCm =
            (metrics.waistCm - reduction.upperBound)...(metrics.waistCm - reduction.lowerBound)
    }
}

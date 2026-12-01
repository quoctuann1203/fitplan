import Foundation

/// Biological sex, used to pick the right body-fat and BMR formula.
public enum Sex: String, Sendable, Codable, CaseIterable {
    case male
    case female
}

/// One set of body measurements taken at a point in time.
///
/// BMI and WHtR are derived on display; body-fat % is computed once at
/// measurement time and stored by the caller.
public struct BodyMetrics: Sendable, Equatable, Codable {
    public var sex: Sex
    public var ageYears: Int
    public var weightKg: Double
    public var heightCm: Double
    public var waistCm: Double
    public var neckCm: Double
    /// Required for the female US Navy formula; ignored for males.
    public var hipCm: Double?

    public init(
        sex: Sex,
        ageYears: Int,
        weightKg: Double,
        heightCm: Double,
        waistCm: Double,
        neckCm: Double,
        hipCm: Double? = nil
    ) {
        self.sex = sex
        self.ageYears = ageYears
        self.weightKg = weightKg
        self.heightCm = heightCm
        self.waistCm = waistCm
        self.neckCm = neckCm
        self.hipCm = hipCm
    }

    public func bmi() throws(FormulaError) -> Double {
        try BodyFormulas.bmi(weightKg: weightKg, heightCm: heightCm)
    }

    public func waistToHeight() throws(FormulaError) -> Double {
        try BodyFormulas.waistToHeight(waistCm: waistCm, heightCm: heightCm)
    }

    public func bodyFatNavy() throws(FormulaError) -> Double {
        try BodyFormulas.bodyFatNavy(
            sex: sex, waistCm: waistCm, neckCm: neckCm, hipCm: hipCm, heightCm: heightCm)
    }

    public func bmrMifflin() throws(FormulaError) -> Double {
        try BodyFormulas.bmrMifflin(
            sex: sex, weightKg: weightKg, heightCm: heightCm, ageYears: ageYears)
    }
}

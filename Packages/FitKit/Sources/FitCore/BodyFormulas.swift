import Foundation

/// Why a formula rejected its input.
public enum FormulaError: Error, Equatable, Sendable {
    /// The value is zero, negative, NaN or infinite.
    case notPositive(field: String)
    /// The value is outside the range the formula is valid for.
    case outOfRange(field: String)
    /// The female US Navy formula needs a hip measurement.
    case missingHip
    /// Circumferences give a non-positive log argument (e.g. waist ≤ neck).
    case inconsistentCircumferences
}

/// BMI bands using the Asian cut-offs (WHO Western Pacific).
public enum BMICategoryAsian: Sendable, Equatable, CaseIterable {
    /// < 18.5
    case underweight
    /// 18.5 – 22.9
    case normal
    /// 23 – 24.9
    case overweight
    /// ≥ 25
    case obese

    /// Exclusive upper cut-off of the band; nil for the open-ended top band.
    public var upperBound: Double? {
        switch self {
        case .underweight: 18.5
        case .normal: 23
        case .overweight: 25
        case .obese: nil
        }
    }
}

/// Pure body-composition and energy formulas. Results are unrounded; round on display.
public enum BodyFormulas {
    /// Default activity factor: lightly active (training 3–5 days/week).
    public static let lightActivityFactor = 1.375
    /// Default daily deficit for recomposition, in kcal.
    public static let recompDeficitKcal: ClosedRange<Double> = 300...500
    /// Protein recommendation in g per kg body weight.
    public static let proteinGramsPerKg: ClosedRange<Double> = 1.6...2.0

    /// BMI = kg / m².
    public static func bmi(weightKg: Double, heightCm: Double) throws(FormulaError) -> Double {
        try requirePositive(weightKg, "weightKg")
        try requirePositive(heightCm, "heightCm")
        let heightM = heightCm / 100
        return weightKg / (heightM * heightM)
    }

    /// Classifies a BMI value with the Asian cut-offs.
    public static func bmiCategoryAsian(_ bmi: Double) throws(FormulaError) -> BMICategoryAsian {
        try requirePositive(bmi, "bmi")
        return BMICategoryAsian.allCases.first { category in
            category.upperBound.map { bmi < $0 } ?? true
        } ?? .obese
    }

    /// Waist-to-height ratio (WHtR).
    public static func waistToHeight(waistCm: Double, heightCm: Double) throws(FormulaError)
        -> Double
    {
        try requirePositive(waistCm, "waistCm")
        try requirePositive(heightCm, "heightCm")
        return waistCm / heightCm
    }

    /// US Navy body-fat %, all lengths in cm.
    ///
    /// - Male: 495 / (1.0324 − 0.19077·log10(waist − neck) + 0.15456·log10(height)) − 450
    /// - Female: 495 / (1.29579 − 0.35004·log10(waist + hip − neck) + 0.22100·log10(height)) − 450
    ///
    /// `hipCm` is required for `.female` and ignored for `.male`.
    public static func bodyFatNavy(
        sex: Sex, waistCm: Double, neckCm: Double, hipCm: Double?, heightCm: Double
    ) throws(FormulaError) -> Double {
        try requirePositive(waistCm, "waistCm")
        try requirePositive(neckCm, "neckCm")
        try requirePositive(heightCm, "heightCm")

        let density: Double
        switch sex {
        case .male:
            let girth = waistCm - neckCm
            guard girth > 0 else { throw .inconsistentCircumferences }
            density = 1.0324 - 0.19077 * log10(girth) + 0.15456 * log10(heightCm)
        case .female:
            guard let hipCm else { throw .missingHip }
            try requirePositive(hipCm, "hipCm")
            let girth = waistCm + hipCm - neckCm
            guard girth > 0 else { throw .inconsistentCircumferences }
            density = 1.29579 - 0.35004 * log10(girth) + 0.22100 * log10(heightCm)
        }

        let percent = 495 / density - 450
        // Outside 2–70 % the inputs are almost certainly mistyped.
        guard (2...70).contains(percent) else { throw .outOfRange(field: "bodyFat") }
        return percent
    }

    /// Mifflin–St Jeor BMR in kcal/day.
    ///
    /// - Male: 10·kg + 6.25·cm − 5·age + 5
    /// - Female: 10·kg + 6.25·cm − 5·age − 161
    public static func bmrMifflin(sex: Sex, weightKg: Double, heightCm: Double, ageYears: Int)
        throws(FormulaError) -> Double
    {
        try requirePositive(weightKg, "weightKg")
        try requirePositive(heightCm, "heightCm")
        guard (15...100).contains(ageYears) else { throw .outOfRange(field: "ageYears") }
        let base = 10 * weightKg + 6.25 * heightCm - 5 * Double(ageYears)
        return base + (sex == .male ? 5 : -161)
    }

    /// TDEE = BMR × activity factor (default 1.375).
    public static func tdee(bmr: Double, activityFactor: Double = lightActivityFactor)
        throws(FormulaError) -> Double
    {
        try requirePositive(bmr, "bmr")
        guard activityFactor.isFinite, (1.2...1.9).contains(activityFactor) else {
            throw .outOfRange(field: "activityFactor")
        }
        return bmr * activityFactor
    }

    /// Daily calorie range for recomposition: TDEE minus a deficit range (default 300–500 kcal).
    ///
    /// Throws if the low end would fall below 1200 kcal.
    public static func calorieTarget(
        tdee: Double, deficitKcal: ClosedRange<Double> = recompDeficitKcal
    ) throws(FormulaError) -> ClosedRange<Double> {
        try requirePositive(tdee, "tdee")
        guard deficitKcal.lowerBound >= 0, deficitKcal.upperBound.isFinite else {
            throw .outOfRange(field: "deficitKcal")
        }
        let low = tdee - deficitKcal.upperBound
        guard low >= 1200 else { throw .outOfRange(field: "calorieTarget") }
        return low...(tdee - deficitKcal.lowerBound)
    }

    /// Daily protein range in grams: 1.6–2.0 g per kg body weight.
    public static func proteinTarget(weightKg: Double) throws(FormulaError) -> ClosedRange<Double> {
        try requirePositive(weightKg, "weightKg")
        return (weightKg * proteinGramsPerKg.lowerBound)...(weightKg * proteinGramsPerKg.upperBound)
    }

    private static func requirePositive(_ value: Double, _ field: String) throws(FormulaError) {
        guard value.isFinite, value > 0 else { throw .notPositive(field: field) }
    }
}

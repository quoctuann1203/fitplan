import Testing

@testable import FitCore

private func approx(_ a: Double, _ b: Double, tol: Double = 0.05) -> Bool {
    abs(a - b) <= tol
}

/// The reference user from CLAUDE.md: male, 26 y, 69 kg, 168 cm, waist 84, neck 37.
private let reference = BodyMetrics(
    sex: .male, ageYears: 26, weightKg: 69, heightCm: 168, waistCm: 84, neckCm: 37)

@Suite("BMI")
struct BMITests {
    @Test func referenceCase() throws {
        #expect(approx(try BodyFormulas.bmi(weightKg: 69, heightCm: 168), 24.4))
        #expect(approx(try reference.bmi(), 24.4))
    }

    @Test(arguments: [
        (18.49, BMICategoryAsian.underweight),
        (18.5, .normal),
        (22.9, .normal),
        (22.99, .normal),
        (23.0, .overweight),
        (24.9, .overweight),
        (24.99, .overweight),
        (25.0, .obese),
        (40.0, .obese),
    ])
    func asianCategoryBoundaries(bmi: Double, expected: BMICategoryAsian) throws {
        #expect(try BodyFormulas.bmiCategoryAsian(bmi) == expected)
    }

    @Test func referenceIsOverweightAsian() throws {
        #expect(try BodyFormulas.bmiCategoryAsian(reference.bmi()) == .overweight)
    }

    @Test(arguments: [0, -1, .nan, .infinity])
    func rejectsBadWeight(weight: Double) {
        #expect(throws: FormulaError.notPositive(field: "weightKg")) {
            try BodyFormulas.bmi(weightKg: weight, heightCm: 168)
        }
    }

    @Test func rejectsZeroHeight() {
        #expect(throws: FormulaError.notPositive(field: "heightCm")) {
            try BodyFormulas.bmi(weightKg: 69, heightCm: 0)
        }
    }

    @Test func categoryRejectsNonPositive() {
        #expect(throws: FormulaError.notPositive(field: "bmi")) {
            try BodyFormulas.bmiCategoryAsian(0)
        }
    }
}

@Suite("BMI band bounds")
struct BMIBandBoundsTests {
    @Test func boundsMatchClassification() throws {
        for category in BMICategoryAsian.allCases {
            guard let bound = category.upperBound else { continue }
            #expect(try BodyFormulas.bmiCategoryAsian(bound - 0.01) == category)
            #expect(try BodyFormulas.bmiCategoryAsian(bound) != category)
        }
        #expect(BMICategoryAsian.obese.upperBound == nil)
    }
}

@Suite("Waist-to-height")
struct WaistToHeightTests {
    @Test func referenceCase() throws {
        #expect(try BodyFormulas.waistToHeight(waistCm: 84, heightCm: 168) == 0.5)
        #expect(try reference.waistToHeight() == 0.5)
    }

    @Test func rejectsNegativeWaist() {
        #expect(throws: FormulaError.notPositive(field: "waistCm")) {
            try BodyFormulas.waistToHeight(waistCm: -84, heightCm: 168)
        }
    }
}

@Suite("US Navy body fat")
struct BodyFatNavyTests {
    @Test func maleReferenceCase() throws {
        let bf = try BodyFormulas.bodyFatNavy(
            sex: .male, waistCm: 84, neckCm: 37, hipCm: nil, heightCm: 168)
        #expect(approx(bf, 18.1))
        #expect(approx(try reference.bodyFatNavy(), 18.1))
    }

    @Test func maleIgnoresHip() throws {
        let without = try BodyFormulas.bodyFatNavy(
            sex: .male, waistCm: 84, neckCm: 37, hipCm: nil, heightCm: 168)
        let with = try BodyFormulas.bodyFatNavy(
            sex: .male, waistCm: 84, neckCm: 37, hipCm: 100, heightCm: 168)
        #expect(without == with)
    }

    @Test func femaleCase() throws {
        let bf = try BodyFormulas.bodyFatNavy(
            sex: .female, waistCm: 70, neckCm: 32, hipCm: 95, heightCm: 165)
        #expect(approx(bf, 24.9))
    }

    @Test func femaleRequiresHip() {
        #expect(throws: FormulaError.missingHip) {
            try BodyFormulas.bodyFatNavy(
                sex: .female, waistCm: 70, neckCm: 32, hipCm: nil, heightCm: 165)
        }
    }

    @Test(arguments: [37.0, 30.0])
    func maleWaistNotAboveNeckThrows(waist: Double) {
        #expect(throws: FormulaError.inconsistentCircumferences) {
            try BodyFormulas.bodyFatNavy(
                sex: .male, waistCm: waist, neckCm: 37, hipCm: nil, heightCm: 168)
        }
    }

    @Test func implausibleResultThrows() {
        // Waist barely above neck gives a nonsensical negative %.
        #expect(throws: FormulaError.outOfRange(field: "bodyFat")) {
            try BodyFormulas.bodyFatNavy(
                sex: .male, waistCm: 38, neckCm: 37, hipCm: nil, heightCm: 168)
        }
    }

    @Test func rejectsZeroNeck() {
        #expect(throws: FormulaError.notPositive(field: "neckCm")) {
            try BodyFormulas.bodyFatNavy(
                sex: .male, waistCm: 84, neckCm: 0, hipCm: nil, heightCm: 168)
        }
    }
}

@Suite("Energy")
struct EnergyTests {
    @Test func bmrReferenceCase() throws {
        let bmr = try BodyFormulas.bmrMifflin(sex: .male, weightKg: 69, heightCm: 168, ageYears: 26)
        #expect(bmr == 1615)
        #expect(try reference.bmrMifflin() == 1615)
    }

    @Test func bmrFemaleIs166Lower() throws {
        let male = try BodyFormulas.bmrMifflin(
            sex: .male, weightKg: 60, heightCm: 160, ageYears: 30)
        let female = try BodyFormulas.bmrMifflin(
            sex: .female, weightKg: 60, heightCm: 160, ageYears: 30)
        #expect(male - female == 166)
    }

    @Test(arguments: [14, 101, 0, -5])
    func bmrRejectsAge(age: Int) {
        #expect(throws: FormulaError.outOfRange(field: "ageYears")) {
            try BodyFormulas.bmrMifflin(sex: .male, weightKg: 69, heightCm: 168, ageYears: age)
        }
    }

    @Test func tdeeDefaultFactor() throws {
        #expect(approx(try BodyFormulas.tdee(bmr: 1615), 2220.625, tol: 1e-9))
    }

    @Test(arguments: [1.0, 2.5, .nan])
    func tdeeRejectsFactor(factor: Double) {
        #expect(throws: FormulaError.outOfRange(field: "activityFactor")) {
            try BodyFormulas.tdee(bmr: 1615, activityFactor: factor)
        }
    }

    @Test func tdeeRejectsZeroBMR() {
        #expect(throws: FormulaError.notPositive(field: "bmr")) {
            try BodyFormulas.tdee(bmr: 0)
        }
    }

    @Test func calorieTargetReference() throws {
        let range = try BodyFormulas.calorieTarget(tdee: 2220.625)
        #expect(approx(range.lowerBound, 1720.625, tol: 1e-9))
        #expect(approx(range.upperBound, 1920.625, tol: 1e-9))
    }

    @Test func calorieTargetCustomDeficit() throws {
        #expect(try BodyFormulas.calorieTarget(tdee: 2000, deficitKcal: 0...200) == 1800...2000)
    }

    @Test func calorieTargetFloorIs1200() throws {
        #expect(try BodyFormulas.calorieTarget(tdee: 1700) == 1200...1400)
        #expect(throws: FormulaError.outOfRange(field: "calorieTarget")) {
            try BodyFormulas.calorieTarget(tdee: 1699)
        }
    }

    @Test func calorieTargetRejectsNegativeDeficit() {
        #expect(throws: FormulaError.outOfRange(field: "deficitKcal")) {
            try BodyFormulas.calorieTarget(tdee: 2200, deficitKcal: -100...300)
        }
    }

    @Test func proteinReference() throws {
        let range = try BodyFormulas.proteinTarget(weightKg: 69)
        #expect(approx(range.lowerBound, 110.4, tol: 1e-9))
        #expect(approx(range.upperBound, 138, tol: 1e-9))
    }

    @Test func proteinRejectsZero() {
        #expect(throws: FormulaError.notPositive(field: "weightKg")) {
            try BodyFormulas.proteinTarget(weightKg: 0)
        }
    }
}

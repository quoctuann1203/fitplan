import Foundation

/// Advice for the meal after a session, scaled to body weight. Guidance only: the app does
/// not log food.
public struct PostWorkoutNutrition: Hashable, Sendable {
    public enum SessionKind: Hashable, Sendable {
        case strength, cardio
    }

    /// Protein in the meal: 0.3–0.4 g/kg (about a quarter of the daily 1.6–2.0 g/kg).
    public static let proteinGramsPerKg: ClosedRange<Double> = 0.3...0.4
    /// Carbohydrate in the meal. Lower after easy cardio, to keep the daily deficit.
    public static let strengthCarbGramsPerKg: ClosedRange<Double> = 0.5...0.8
    public static let cardioCarbGramsPerKg: ClosedRange<Double> = 0.3...0.5
    /// Eat within this many hours of finishing.
    public static let withinHours = 2
    /// Water to drink in the first hour, in ml.
    public static let waterMl: ClosedRange<Int> = 400...600

    public let kind: SessionKind
    public let proteinGrams: ClosedRange<Double>
    public let carbGrams: ClosedRange<Double>

    public init(kind: SessionKind, weightKg: Double) throws(FormulaError) {
        guard weightKg > 0, weightKg.isFinite else { throw .notPositive(field: "weightKg") }
        self.kind = kind
        let p = Self.proteinGramsPerKg
        proteinGrams = (weightKg * p.lowerBound)...(weightKg * p.upperBound)
        let c = kind == .strength ? Self.strengthCarbGramsPerKg : Self.cardioCarbGramsPerKg
        carbGrams = (weightKg * c.lowerBound)...(weightKg * c.upperBound)
    }

    /// Easy Vietnamese meals that fit the targets.
    public var mealIdeas: [String] {
        switch kind {
        case .strength:
            [
                "Cơm (1 bát) + ức gà hoặc cá áp chảo 120–150 g + rau luộc",
                "Bún/phở bò, thêm trứng, ít nước béo",
                "2 lát bánh mì + 3 trứng + 1 hộp sữa chua không đường",
            ]
        case .cardio:
            [
                "Sữa chua Hy Lạp + 1 quả chuối",
                "2 trứng luộc + 1 củ khoai lang nhỏ",
                "Đậu phụ sốt cà chua + nửa bát cơm + rau xanh",
            ]
        }
    }
}

extension BodyFormulas {
    /// MET used for a home strength or circuit session (moderate–vigorous calisthenics).
    public static let homeWorkoutMET = 5.0

    /// Energy burned in an activity: MET × 3.5 × kg / 200 per minute.
    public static func activeKcal(met: Double, weightKg: Double, minutes: Double)
        throws(FormulaError) -> Double
    {
        guard met > 0, met.isFinite else { throw .notPositive(field: "met") }
        guard weightKg > 0, weightKg.isFinite else { throw .notPositive(field: "weightKg") }
        guard minutes >= 0, minutes.isFinite else { throw .outOfRange(field: "minutes") }
        return met * 3.5 * weightKg / 200 * minutes
    }
}

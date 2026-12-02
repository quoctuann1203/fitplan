import Foundation

/// Display formatting in `vi_VN` (docs/design-system.md §2). Every number on screen goes through here.
public enum FitFormat {
    public static let locale = Locale(identifier: "vi_VN")
    /// U+2212, typographic minus for signed changes.
    public static let minus = "\u{2212}"
    /// U+00A0 between a number and its unit, so "69,0 kg" never breaks across lines.
    public static let unitSpace = "\u{00A0}"

    // MARK: Numbers

    /// Exactly `fractionDigits` decimals: `number(69, fractionDigits: 1)` → "69,0".
    public static func number(_ value: Double, fractionDigits: Int) -> String {
        value.formatted(.number.precision(.fractionLength(fractionDigits)).locale(locale))
    }

    /// Up to `maxFractionDigits` decimals, trailing zeros dropped: 84 → "84", 84.5 → "84,5".
    public static func number(_ value: Double, maxFractionDigits: Int) -> String {
        value.formatted(.number.precision(.fractionLength(0...maxFractionDigits)).locale(locale))
    }

    /// Integer with thousands separator: 1920 → "1.920".
    public static func integer(_ value: Int) -> String {
        value.formatted(.number.locale(locale))
    }

    // MARK: Units (value strings are for MetricCard, which draws the unit separately)

    public static func weightValue(_ kg: Double) -> String { number(kg, fractionDigits: 1) }
    /// "69,0 kg"
    public static func weight(_ kg: Double) -> String { "\(weightValue(kg))\(unitSpace)kg" }

    public static func lengthValue(_ cm: Double) -> String { number(cm, maxFractionDigits: 1) }
    /// "84 cm", "84,5 cm"
    public static func length(_ cm: Double) -> String { "\(lengthValue(cm))\(unitSpace)cm" }

    /// `percent` is already a percentage (18.1, not 0.181).
    public static func percentValue(_ percent: Double) -> String {
        number(percent, fractionDigits: 1)
    }
    /// "18,1%"
    public static func percent(_ percent: Double) -> String { "\(percentValue(percent))%" }

    public static func kcalValue(_ kcal: Double) -> String { integer(Int(kcal.rounded())) }
    /// "1.920 kcal"
    public static func kcal(_ kcal: Double) -> String { "\(kcalValue(kcal))\(unitSpace)kcal" }
    /// "1.720–1.920 kcal"
    public static func kcal(_ range: ClosedRange<Double>) -> String {
        "\(kcalValue(range.lowerBound))–\(kcalValue(range.upperBound))\(unitSpace)kcal"
    }

    /// "110–138 g"
    public static func grams(_ range: ClosedRange<Double>) -> String {
        "\(integer(Int(range.lowerBound.rounded())))–\(integer(Int(range.upperBound.rounded())))"
            + "\(unitSpace)g"
    }

    /// Signed change with a typographic minus: "+0,5 kg", "−1 cm", "0 kg".
    /// Pass `unit: "%"` for percentages (no space): "−0,8%".
    public static func change(_ delta: Double, fractionDigits: Int = 1, unit: String) -> String {
        let magnitude = number(abs(delta), maxFractionDigits: fractionDigits)
        let rounded = (abs(delta) * pow(10, Double(fractionDigits))).rounded()
        let sign = rounded == 0 ? "" : (delta > 0 ? "+" : minus)
        let separator = unit == "%" ? "" : unitSpace
        return "\(sign)\(magnitude)\(separator)\(unit)"
    }

    // MARK: Workout

    /// "3 hiệp × 12"
    public static func setsReps(sets: Int, reps: Int) -> String {
        "\(sets)\(unitSpace)hiệp × \(reps)"
    }
    /// "3 hiệp × 30 giây"
    public static func setsSeconds(sets: Int, seconds: Int) -> String {
        "\(sets)\(unitSpace)hiệp × \(seconds)\(unitSpace)giây"
    }
    /// "3 hiệp × 8–12" ("3 hiệp × 10" when the range is one value).
    public static func setsReps(sets: Int, reps: ClosedRange<Int>) -> String {
        "\(sets)\(unitSpace)hiệp × \(range(reps))"
    }
    /// "3 hiệp × 20–40 giây"
    public static func setsSeconds(sets: Int, seconds: ClosedRange<Int>) -> String {
        "\(sets)\(unitSpace)hiệp × \(range(seconds))\(unitSpace)giây"
    }
    /// Appends "mỗi bên" to a target: "3 hiệp × 8–12 mỗi bên".
    public static func perSide(_ target: String) -> String { "\(target) mỗi\(unitSpace)bên" }
    /// Single rep target in the player: "×12".
    public static func reps(_ reps: Int) -> String { "×\(integer(reps))" }
    /// "12 lần"
    public static func times(_ count: Int) -> String { "\(integer(count))\(unitSpace)lần" }
    /// "Hiệp 2/3"
    public static func set(_ set: Int, of total: Int) -> String {
        "Hiệp\(unitSpace)\(fraction(set, of: total))"
    }
    /// "Vòng 2/4"
    public static func round(_ round: Int, of total: Int) -> String {
        "Vòng\(unitSpace)\(fraction(round, of: total))"
    }
    /// "400–600 ml"
    public static func milliliters(_ ml: ClosedRange<Int>) -> String {
        "\(range(ml))\(unitSpace)ml"
    }
    /// "60 giây"
    public static func seconds(_ seconds: Int) -> String { "\(seconds)\(unitSpace)giây" }
    /// "Ngày 17/84"
    public static func programDay(_ day: Int, of total: Int) -> String {
        "Ngày\(unitSpace)\(fraction(day, of: total))"
    }
    /// "Tuần 3/12"
    public static func week(_ week: Int, of total: Int) -> String {
        "Tuần\(unitSpace)\(fraction(week, of: total))"
    }
    /// "2/3"
    public static func fraction(_ value: Int, of total: Int) -> String { "\(value)/\(total)" }
    /// "8–12", or "10" when both ends are equal.
    public static func range(_ range: ClosedRange<Int>) -> String {
        range.lowerBound == range.upperBound
            ? integer(range.lowerBound)
            : "\(integer(range.lowerBound))–\(integer(range.upperBound))"
    }
    /// "45 phút"
    public static func minutes(_ minutes: Int) -> String { "\(minutes)\(unitSpace)phút" }
    /// "6 bài"
    public static func exerciseCount(_ count: Int) -> String { "\(count)\(unitSpace)bài" }

    /// Session length for a MetricCard value: whole minutes, or seconds under a minute.
    /// Pair with `durationUnit`: 44 → "44" "giây", 754 → "13" "phút".
    public static func durationValue(_ seconds: TimeInterval) -> String {
        let s = max(0, seconds)
        return s < 60 ? integer(Int(s.rounded())) : integer(Int((s / 60).rounded()))
    }
    public static func durationUnit(_ seconds: TimeInterval) -> String {
        max(0, seconds) < 60 ? "giây" : "phút"
    }

    /// Countdown "m:ss": 90 → "1:30", 5 → "0:05". Rounds partial seconds up.
    public static func timer(_ seconds: TimeInterval) -> String {
        let total = max(0, Int(seconds.rounded(.up)))
        let secs = total % 60
        return "\(total / 60):\(secs < 10 ? "0" : "")\(secs)"
    }

    // MARK: Dates

    /// "T2, 8/12" ("CN, 7/12" for Sunday).
    public static func day(_ date: Date, calendar: Calendar = .current) -> String {
        let c = calendar.dateComponents([.weekday, .day, .month], from: date)
        let weekday = c.weekday.map { $0 == 1 ? "CN" : "T\($0)" } ?? ""
        return "\(weekday), \(c.day ?? 0)/\(c.month ?? 0)"
    }

    /// "8/12", for chart axes.
    public static func dayMonth(_ date: Date, calendar: Calendar = .current) -> String {
        let c = calendar.dateComponents([.day, .month], from: date)
        return "\(c.day ?? 0)/\(c.month ?? 0)"
    }

    /// 24-hour "18:30", "07:05".
    public static func time(_ date: Date, calendar: Calendar = .current) -> String {
        let c = calendar.dateComponents([.hour, .minute], from: date)
        return "\(twoDigits(c.hour ?? 0)):\(twoDigits(c.minute ?? 0))"
    }

    private static func twoDigits(_ n: Int) -> String { n < 10 ? "0\(n)" : "\(n)" }
}

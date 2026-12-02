import Foundation
import Testing

@testable import FitDesign

/// Expected strings are written with a normal space; FitFormat uses U+00A0 before units.
private func nb(_ s: String) -> String { s.replacingOccurrences(of: " ", with: "\u{00A0}") }

@Suite("FitFormat vi_VN")
struct FitFormatTests {
    @Test func unitsMatchDesignSystemExamples() {
        #expect(FitFormat.weight(69) == nb("69,0 kg"))
        #expect(FitFormat.length(84) == nb("84 cm"))
        #expect(FitFormat.length(84.5) == nb("84,5 cm"))
        #expect(FitFormat.percent(18.148) == "18,1%")
        #expect(FitFormat.kcal(1920) == nb("1.920 kcal"))
        #expect(FitFormat.kcal(1720.625...1920.625) == nb("1.721–1.921 kcal"))
        #expect(FitFormat.grams(110.4...138) == nb("110–138 g"))
    }

    @Test func signedChanges() {
        #expect(FitFormat.change(0.5, unit: "kg") == nb("+0,5 kg"))
        #expect(FitFormat.change(-1, unit: "cm") == nb("\u{2212}1 cm"))
        #expect(FitFormat.change(-0.8, unit: "%") == "\u{2212}0,8%")
        #expect(FitFormat.change(0.04, unit: "kg") == nb("0 kg"))
        #expect(FitFormat.change(-0.04, unit: "kg") == nb("0 kg"))
    }

    @Test func player() {
        #expect(FitFormat.reps(12) == "×12")
        #expect(FitFormat.times(12) == nb("12 lần"))
        #expect(FitFormat.programDay(17, of: 84) == nb("Ngày 17/84"))
        #expect(FitFormat.set(2, of: 3) == nb("Hiệp 2/3"))
        #expect(FitFormat.round(1, of: 4) == nb("Vòng 1/4"))
        #expect(FitFormat.milliliters(400...600) == nb("400–600 ml"))
        #expect(FitFormat.durationValue(44) == "44")
        #expect(FitFormat.durationUnit(44) == "giây")
        #expect(FitFormat.durationValue(754) == "13")
        #expect(FitFormat.durationUnit(754) == "phút")
        #expect(FitFormat.durationValue(60) == "1")
    }

    @Test func timer() {
        #expect(FitFormat.timer(90) == "1:30")
        #expect(FitFormat.timer(5) == "0:05")
        #expect(FitFormat.timer(4.2) == "0:05")
        #expect(FitFormat.timer(0) == "0:00")
        #expect(FitFormat.timer(-3) == "0:00")
    }

    @Test func workout() {
        #expect(FitFormat.setsReps(sets: 3, reps: 12) == "3\u{00A0}hiệp × 12")
        #expect(FitFormat.minutes(45) == nb("45 phút"))
        #expect(FitFormat.setsReps(sets: 3, reps: 8...12) == "3\u{00A0}hiệp × 8–12")
        #expect(FitFormat.setsReps(sets: 2, reps: 10...10) == "2\u{00A0}hiệp × 10")
        #expect(
            FitFormat.setsSeconds(sets: 3, seconds: 20...40) == "3\u{00A0}hiệp × 20–40\u{00A0}giây")
        #expect(FitFormat.perSide("10") == "10 mỗi\u{00A0}bên")
        #expect(FitFormat.seconds(60) == nb("60 giây"))
        #expect(FitFormat.week(3, of: 12) == nb("Tuần 3/12"))
        #expect(FitFormat.range(1000...1200) == "1.000–1.200")
    }

    @Test func dayAndTime() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try #require(TimeZone(identifier: "Asia/Ho_Chi_Minh"))
        // Monday 8 Dec 2025, 18:30 local.
        let monday = try #require(
            calendar.date(from: DateComponents(year: 2025, month: 12, day: 8, hour: 18, minute: 30))
        )
        #expect(FitFormat.day(monday, calendar: calendar) == "T2, 8/12")
        #expect(FitFormat.time(monday, calendar: calendar) == "18:30")

        let sunday = try #require(
            calendar.date(from: DateComponents(year: 2025, month: 12, day: 14, hour: 7, minute: 5)))
        #expect(FitFormat.day(sunday, calendar: calendar) == "CN, 14/12")
        #expect(FitFormat.time(sunday, calendar: calendar) == "07:05")
    }
}

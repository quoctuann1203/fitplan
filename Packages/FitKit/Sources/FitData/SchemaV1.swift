import FitCore
import Foundation
import SwiftData

/// When a measurement or fitness test was taken within the 12-week program.
public enum MeasurementKind: String, Sendable, Codable, CaseIterable {
    case baseline
    case weekly
    case final
}

/// First persisted schema. Never edit after release: add `SchemaV2` plus a migration stage.
public enum SchemaV1: VersionedSchema {
    public static let versionIdentifier = Schema.Version(1, 0, 0)

    public static var models: [any PersistentModel.Type] {
        [UserProfile.self, Measurement.self, FitnessTest.self]
    }

    /// The single user of the app.
    @Model
    public final class UserProfile {
        public var id: UUID
        public var createdAt: Date
        public var sexRaw: String
        public var birthYear: Int
        public var heightCm: Double
        /// Day 1 of the 12-week program.
        public var programStartDate: Date
        public var daysPerWeek: Int
        /// `Calendar` weekday numbers (1 = Sunday … 7 = Saturday), sorted.
        public var weekdays: [Int]
        public var sessionMinutes: Int
        public var reminderHour: Int
        public var reminderMinute: Int
        public var equipmentRaw: [String]
        /// PAR-Q answers in question order; true = "Có".
        public var parqAnswers: [Bool]

        public var sex: Sex {
            get { Sex(rawValue: sexRaw) ?? .male }
            set { sexRaw = newValue.rawValue }
        }

        public var preferences: TrainingPreferences {
            get {
                TrainingPreferences(
                    daysPerWeek: daysPerWeek, weekdays: Set(weekdays),
                    sessionMinutes: sessionMinutes, reminderHour: reminderHour,
                    reminderMinute: reminderMinute,
                    equipment: Set(equipmentRaw.compactMap(Equipment.init(rawValue:))))
            }
            set {
                daysPerWeek = newValue.daysPerWeek
                weekdays = newValue.weekdays.sorted()
                sessionMinutes = newValue.sessionMinutes
                reminderHour = newValue.reminderHour
                reminderMinute = newValue.reminderMinute
                equipmentRaw = newValue.equipment.map(\.rawValue).sorted()
            }
        }

        /// True if any PAR-Q answer was "Có": the app suggests seeing a doctor first.
        public var parqNeedsDoctor: Bool { parqAnswers.contains(true) }

        public func ageYears(at date: Date, calendar: Calendar) -> Int {
            age(birthYear: birthYear, at: date, calendar: calendar)
        }

        public init(
            id: UUID = UUID(),
            createdAt: Date,
            sex: Sex,
            birthYear: Int,
            heightCm: Double,
            programStartDate: Date,
            preferences: TrainingPreferences,
            parqAnswers: [Bool]
        ) {
            self.id = id
            self.createdAt = createdAt
            self.sexRaw = sex.rawValue
            self.birthYear = birthYear
            self.heightCm = heightCm
            self.programStartDate = programStartDate
            self.daysPerWeek = preferences.daysPerWeek
            self.weekdays = preferences.weekdays.sorted()
            self.sessionMinutes = preferences.sessionMinutes
            self.reminderHour = preferences.reminderHour
            self.reminderMinute = preferences.reminderMinute
            self.equipmentRaw = preferences.equipment.map(\.rawValue).sorted()
            self.parqAnswers = parqAnswers
        }
    }

    /// Body measurements. BMI and WHtR are derived on display; body-fat % is stored as measured.
    @Model
    public final class Measurement {
        public var id: UUID
        public var date: Date
        public var kindRaw: String
        public var weightKg: Double
        public var waistCm: Double
        public var neckCm: Double
        public var hipCm: Double?
        /// US Navy body-fat % computed at measurement time; nil if the inputs were implausible.
        public var bodyFatPercent: Double?
        public var note: String?

        public var kind: MeasurementKind {
            get { MeasurementKind(rawValue: kindRaw) ?? .weekly }
            set { kindRaw = newValue.rawValue }
        }

        public init(
            id: UUID = UUID(),
            date: Date,
            kind: MeasurementKind,
            weightKg: Double,
            waistCm: Double,
            neckCm: Double,
            hipCm: Double? = nil,
            bodyFatPercent: Double? = nil,
            note: String? = nil
        ) {
            self.id = id
            self.date = date
            self.kindRaw = kind.rawValue
            self.weightKg = weightKg
            self.waistCm = waistCm
            self.neckCm = neckCm
            self.hipCm = hipCm
            self.bodyFatPercent = bodyFatPercent
            self.note = note
        }
    }

    /// Home fitness test: max push-ups, squats in 60 s, longest plank hold.
    @Model
    public final class FitnessTest {
        public var id: UUID
        public var date: Date
        public var kindRaw: String
        public var pushUps: Int
        public var squatsIn60s: Int
        public var plankSeconds: Int
        public var note: String?

        public var kind: MeasurementKind {
            get { MeasurementKind(rawValue: kindRaw) ?? .weekly }
            set { kindRaw = newValue.rawValue }
        }

        public init(
            id: UUID = UUID(),
            date: Date,
            kind: MeasurementKind,
            pushUps: Int,
            squatsIn60s: Int,
            plankSeconds: Int,
            note: String? = nil
        ) {
            self.id = id
            self.date = date
            self.kindRaw = kind.rawValue
            self.pushUps = pushUps
            self.squatsIn60s = squatsIn60s
            self.plankSeconds = plankSeconds
            self.note = note
        }
    }
}

public typealias UserProfile = SchemaV1.UserProfile
/// Named `BodyMeasurement` so it does not clash with `Foundation.Measurement`.
public typealias BodyMeasurement = SchemaV1.Measurement
public typealias FitnessTest = SchemaV1.FitnessTest

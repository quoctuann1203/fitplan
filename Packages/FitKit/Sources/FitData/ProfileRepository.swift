import FitCore
import Foundation
import SwiftData

/// What onboarding collects about the user (measurements are stored separately).
public struct ProfileInput: Sendable, Equatable {
    /// Number of PAR-Q questions.
    public static let parqQuestionCount = 7

    public var sex: Sex
    public var birthYear: Int
    public var heightCm: Double
    public var preferences: TrainingPreferences
    public var parqAnswers: [Bool]

    public init(
        sex: Sex, birthYear: Int, heightCm: Double,
        preferences: TrainingPreferences = .defaults,
        parqAnswers: [Bool] = Array(repeating: false, count: parqQuestionCount)
    ) {
        self.sex = sex
        self.birthYear = birthYear
        self.heightCm = heightCm
        self.preferences = preferences
        self.parqAnswers = parqAnswers
    }
}

/// Reads and writes the single `UserProfile`.
@MainActor
public final class ProfileRepository {
    private let context: ModelContext

    public init(context: ModelContext) {
        self.context = context
    }

    /// The user's profile, or nil before onboarding.
    public func current() throws -> UserProfile? {
        var descriptor = FetchDescriptor<UserProfile>(sortBy: [SortDescriptor(\.createdAt)])
        descriptor.fetchLimit = 1
        return try context.fetch(descriptor).first
    }

    /// Creates the profile, or updates it if one already exists (there is only ever one).
    /// Throws `FormulaError` for an invalid age (15–100 at `now`), height or preferences.
    @discardableResult
    public func save(
        _ input: ProfileInput, programStartDate: Date, now: Date, calendar: Calendar = .current
    ) throws -> UserProfile {
        // Validate through the same rules the formulas use.
        _ = try BodyFormulas.bmrMifflin(
            sex: input.sex, weightKg: 1, heightCm: input.heightCm,
            ageYears: age(birthYear: input.birthYear, at: now, calendar: calendar))
        try input.preferences.validate()
        guard input.parqAnswers.count == ProfileInput.parqQuestionCount else {
            throw FormulaError.outOfRange(field: "parqAnswers")
        }

        let profile: UserProfile
        if let existing = try current() {
            existing.sex = input.sex
            existing.birthYear = input.birthYear
            existing.heightCm = input.heightCm
            existing.programStartDate = programStartDate
            existing.preferences = input.preferences
            existing.parqAnswers = input.parqAnswers
            profile = existing
        } else {
            profile = UserProfile(
                createdAt: now, sex: input.sex, birthYear: input.birthYear,
                heightCm: input.heightCm, programStartDate: programStartDate,
                preferences: input.preferences, parqAnswers: input.parqAnswers)
            context.insert(profile)
        }
        try context.save()
        return profile
    }
}

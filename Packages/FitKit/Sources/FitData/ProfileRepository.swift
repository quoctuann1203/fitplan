import FitCore
import Foundation
import SwiftData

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
    @discardableResult
    public func save(
        sex: Sex, ageYears: Int, heightCm: Double, programStartDate: Date, now: Date
    ) throws -> UserProfile {
        // Validate through the same rules the formulas use.
        _ = try BodyFormulas.bmrMifflin(
            sex: sex, weightKg: 1, heightCm: heightCm, ageYears: ageYears)

        let profile: UserProfile
        if let existing = try current() {
            existing.sex = sex
            existing.ageYears = ageYears
            existing.heightCm = heightCm
            existing.programStartDate = programStartDate
            profile = existing
        } else {
            profile = UserProfile(
                createdAt: now, sex: sex, ageYears: ageYears, heightCm: heightCm,
                programStartDate: programStartDate)
            context.insert(profile)
        }
        try context.save()
        return profile
    }
}

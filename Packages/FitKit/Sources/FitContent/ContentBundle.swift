import FitCore
import Foundation

/// Everything bundled from `content/build`, loaded once at launch and passed to features.
public struct ContentBundle: Sendable {
    public let exercises: ExerciseCatalog
    public let programs: ProgramCatalog

    public init(exercises: ExerciseCatalog, programs: ProgramCatalog) {
        self.exercises = exercises
        self.programs = programs
    }

    /// The bundle shipped in the app.
    public static func bundled() throws -> ContentBundle {
        try ContentBundle(exercises: .bundled(), programs: .bundled())
    }

    /// Id of the program new users are put on.
    public static let defaultProgramID = "home-recomp-12w"

    public var defaultProgram: ProgramDefinition? { programs.program(id: Self.defaultProgramID) }

    /// What `planned` contains for this user: their session length and the exercises their
    /// equipment allows.
    public func outline(
        for planned: PlannedWorkout, program: ProgramDefinition, preferences: TrainingPreferences
    ) throws -> WorkoutOutline {
        try ProgramEngine().outline(
            for: planned, program: program, sessionMinutes: preferences.sessionMinutes,
            canDo: { exercises.canDo($0, with: preferences.equipment) })
    }
}

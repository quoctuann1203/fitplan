import FitCore
import Foundation

/// Loads exercise/program JSON bundled from `content/build`.
public enum FitContent {
    public static let bundleIdentifier = "FitContent"
    /// Version of `exercises.json` this code reads; bump with `scripts/build_content.py`.
    public static let supportedFormatVersion = 1
}

public enum ContentError: Error, Equatable {
    case missingResource(String)
    case unsupportedFormat(Int)
}

/// Reviewed exercises shipped in the app (built by `make content`).
public struct ExerciseCatalog: Sendable {
    private struct Payload: Decodable {
        let formatVersion: Int
        let exercises: [Exercise]
    }

    public let exercises: [Exercise]
    private let byID: [String: Exercise]

    public init(data: Data) throws {
        let payload = try JSONDecoder().decode(Payload.self, from: data)
        guard payload.formatVersion == FitContent.supportedFormatVersion else {
            throw ContentError.unsupportedFormat(payload.formatVersion)
        }
        exercises = payload.exercises
        byID = Dictionary(payload.exercises.map { ($0.id, $0) }, uniquingKeysWith: { a, _ in a })
    }

    /// The catalog bundled in FitContent's `BundledContent`.
    public static func bundled() throws -> ExerciseCatalog {
        guard
            let url = Bundle.module.url(
                forResource: "exercises", withExtension: "json", subdirectory: "BundledContent")
        else { throw ContentError.missingResource("exercises.json") }
        return try ExerciseCatalog(data: Data(contentsOf: url))
    }

    public func exercise(id: String) -> Exercise? { byID[id] }

    public func easier(than exercise: Exercise) -> Exercise? {
        exercise.easier.flatMap { byID[$0] }
    }

    public func harder(than exercise: Exercise) -> Exercise? {
        exercise.harder.flatMap { byID[$0] }
    }

}

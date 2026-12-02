import FitCore
import Foundation

/// FitCore's onboarding equipment; the module name is shadowed by the `FitCore` enum.
typealias OwnedEquipment = Equipment

/// Programs shipped in the app (built by `make content`). A program is only built once every
/// exercise it references is reviewed, so this can be empty.
public struct ProgramCatalog: Sendable {
    private struct Payload: Decodable {
        let formatVersion: Int
        let programs: [ProgramDefinition]
    }

    public let programs: [ProgramDefinition]

    public init(data: Data) throws {
        let payload = try JSONDecoder().decode(Payload.self, from: data)
        guard payload.formatVersion == FitContent.supportedFormatVersion else {
            throw ContentError.unsupportedFormat(payload.formatVersion)
        }
        programs = payload.programs
    }

    /// The catalog bundled in FitContent's `BundledContent`.
    public static func bundled() throws -> ProgramCatalog {
        guard
            let url = Bundle.module.url(
                forResource: "programs", withExtension: "json", subdirectory: "BundledContent")
        else { throw ContentError.missingResource("programs.json") }
        return try ProgramCatalog(data: Data(contentsOf: url))
    }

    public func program(id: String) -> ProgramDefinition? { programs.first { $0.id == id } }
}

extension Exercise.Equipment {
    /// The onboarding equipment this needs; nil for furniture every home has (chair, table).
    var requiredEquipment: OwnedEquipment? {
        switch self {
        case .dumbbell: .dumbbell
        case .band: .resistanceBand
        case .chair, .table: nil
        }
    }
}

extension ExerciseCatalog {
    /// Whether the exercise is in the catalog and the user owns what it needs.
    /// Pass as `canDo` to `ProgramEngine.outline`.
    public func canDo(_ id: String, with owned: Set<Equipment>) -> Bool {
        guard let exercise = exercise(id: id) else { return false }
        return exercise.equipment.allSatisfy { need in
            need.requiredEquipment.map(owned.contains) ?? true
        }
    }
}

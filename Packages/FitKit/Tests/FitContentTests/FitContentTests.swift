import FitCore
import Foundation
import Testing

@testable import FitContent

/// `content/` at the repo root, found from this file's location.
private let contentDirectory = URL(fileURLWithPath: #filePath)
    .deletingLastPathComponent()  // FitContentTests
    .deletingLastPathComponent()  // Tests
    .deletingLastPathComponent()  // FitKit
    .deletingLastPathComponent()  // Packages
    .deletingLastPathComponent()  // repo root
    .appendingPathComponent("content")

private func sourceExercises() throws -> [Exercise] {
    let directory = contentDirectory.appendingPathComponent("exercises")
    return try FileManager.default.contentsOfDirectory(
        at: directory, includingPropertiesForKeys: nil
    )
    .filter { $0.pathExtension == "json" }
    .sorted { $0.lastPathComponent < $1.lastPathComponent }
    .map { try JSONDecoder().decode(Exercise.self, from: Data(contentsOf: $0)) }
}

private func fixture(
    easier: String? = nil, formatVersion: Int = 1,
    videoJSON: String? =
        #"{"youtube": "https://youtu.be/IODxDxX7oi4", "credit": "Calisthenicmovement"}"#
) -> Data {
    let easierJSON = easier.map { "\"\($0)\"" } ?? "null"
    let video = videoJSON.map { ", \"video\": \($0)" } ?? ""
    return Data(
        """
        {"formatVersion": \(formatVersion), "exercises": [
          {"id": "push-up", "name": "Push-Up", "reviewed": true, "pattern": "push_horizontal",
           "equipment": [], "muscles": ["Ngực"], "measure": "reps", "perSide": false,
           "summary": "Hạ ngực rồi đẩy lên", "steps": ["a", "b", "c"], "breathing": "Thở ra khi đẩy lên.",
           "mistakes": [{"mistake": "x", "fix": "y"}, {"mistake": "z", "fix": "w"}],
           "easier": \(easierJSON), "harder": null\(video)}
        ]}
        """.utf8)
}

@Test func bundledCatalogLoads() throws {
    let catalog = try ExerciseCatalog.bundled()
    #expect(catalog.exercises.allSatisfy { $0.reviewed })
}

@Test func catalogDecodesAndResolvesLinks() throws {
    let catalog = try ExerciseCatalog(data: fixture(easier: "knee-push-up"))
    let pushUp = try #require(catalog.exercise(id: "push-up"))
    #expect(pushUp.pattern == .pushHorizontal)
    #expect(pushUp.measure == .reps)
    #expect(catalog.easier(than: pushUp) == nil)  // not in catalog
}

@Test func catalogRejectsExerciseWithoutVideo() {
    #expect(throws: DecodingError.self) {
        try ExerciseCatalog(data: fixture(videoJSON: nil))
    }
}

@Test func videoDecodesAndClips() throws {
    let catalog = try ExerciseCatalog(
        data: fixture(
            videoJSON:
                #"{"youtube": "https://youtu.be/IODxDxX7oi4?t=12", "end": 60, "credit": "Calisthenicmovement"}"#
        ))
    let video = try #require(catalog.exercise(id: "push-up")).video
    #expect(video.credit == "Calisthenicmovement")
    let parsed = try #require(video.youTubeVideo)
    #expect(parsed.id == "IODxDxX7oi4")
    #expect(parsed.startSeconds == 12)  // from ?t=
    #expect(parsed.endSeconds == 60)
}

@Test func videoStartOverridesLink() throws {
    let catalog = try ExerciseCatalog(
        data: fixture(
            videoJSON:
                #"{"youtube": "https://youtu.be/IODxDxX7oi4?t=12", "start": 5, "credit": "x"}"#
        ))
    #expect(catalog.exercise(id: "push-up")?.video.youTubeVideo?.startSeconds == 5)
}

@Test func invalidVideoLinkGivesNoVideo() throws {
    let catalog = try ExerciseCatalog(
        data: fixture(videoJSON: #"{"youtube": "https://vimeo.com/123", "credit": "x"}"#))
    #expect(catalog.exercise(id: "push-up")?.video.youTubeVideo == nil)
}

@Test func catalogRejectsUnknownFormat() {
    #expect(throws: ContentError.unsupportedFormat(2)) {
        try ExerciseCatalog(data: fixture(formatVersion: 2))
    }
}

@Test func sourceExercisesFollowContentRules() throws {
    let exercises = try sourceExercises()
    #expect(exercises.count == 25)
    let ids = Set(exercises.map(\.id))
    #expect(ids.count == exercises.count)
    for exercise in exercises {
        #expect((3...4).contains(exercise.steps.count), "\(exercise.id) steps")
        #expect((2...3).contains(exercise.mistakes.count), "\(exercise.id) mistakes")
        #expect(!exercise.breathing.isEmpty, "\(exercise.id) breathing")
        for link in [exercise.easier, exercise.harder].compactMap({ $0 }) {
            #expect(ids.contains(link) && link != exercise.id, "\(exercise.id) → \(link)")
        }
        #expect(exercise.video.youTubeVideo != nil, "\(exercise.id) video link")
        #expect(!exercise.video.credit.isEmpty, "\(exercise.id) video credit")
    }
}

@Test func everySourceExerciseHasADistinctVideo() throws {
    let ids = try sourceExercises().compactMap { $0.video.youTubeVideo?.id }
    #expect(ids.count == 25)
    #expect(Set(ids).count == ids.count)
}

@Test func bundledProgramsUseOnlyBundledExercises() throws {
    let exercises = try ExerciseCatalog.bundled()
    for program in try ProgramCatalog.bundled().programs {
        for id in program.exerciseIDs {
            #expect(exercises.exercise(id: id) != nil, "\(program.id) → \(id)")
        }
    }
}

@Test func sourceProgramsReferenceExistingExercises() throws {
    let ids = Set(try sourceExercises().map(\.id))
    let directory = contentDirectory.appendingPathComponent("programs")
    let files = try FileManager.default.contentsOfDirectory(
        at: directory, includingPropertiesForKeys: nil
    )
    .filter { $0.pathExtension == "json" }
    #expect(!files.isEmpty)
    for file in files {
        let program = try JSONDecoder().decode(ProgramDefinition.self, from: Data(contentsOf: file))
        #expect(program.id == file.deletingPathExtension().lastPathComponent)
        #expect(program.exerciseIDs.isSubset(of: ids), "\(program.id)")
    }
}

@Test func canDoChecksCatalogAndEquipment() throws {
    let json = """
        {"formatVersion": 1, "exercises": [
          {"id": "goblet-squat", "name": "Goblet Squat", "reviewed": true, "pattern": "squat",
           "equipment": ["dumbbell"], "muscles": ["Đùi"], "measure": "reps", "perSide": false,
           "summary": "s", "steps": ["a", "b", "c"], "breathing": "b",
           "mistakes": [{"mistake": "x", "fix": "y"}, {"mistake": "z", "fix": "w"}],
           "easier": null, "harder": null, "video": {"youtube": "OmPAYXdeRAo", "credit": "c"}},
          {"id": "inverted-table-row", "name": "Row", "reviewed": true, "pattern": "pull",
           "equipment": ["table"], "muscles": ["Lưng"], "measure": "reps", "perSide": false,
           "summary": "s", "steps": ["a", "b", "c"], "breathing": "b",
           "mistakes": [{"mistake": "x", "fix": "y"}, {"mistake": "z", "fix": "w"}],
           "easier": null, "harder": null, "video": {"youtube": "IODxDxX7oi4", "credit": "c"}}
        ]}
        """
    let catalog = try ExerciseCatalog(data: Data(json.utf8))
    #expect(catalog.canDo("goblet-squat", with: [.mat, .dumbbell]))
    #expect(!catalog.canDo("goblet-squat", with: [.mat]))
    #expect(catalog.canDo("inverted-table-row", with: []), "furniture needs nothing")
    #expect(!catalog.canDo("push-up", with: [.dumbbell]), "not in catalog")
}

@Test(arguments: ["easier", "harder"])
func progressionChainsHaveNoLoops(direction: String) throws {
    let link: (Exercise) -> String? = direction == "easier" ? { $0.easier } : { $0.harder }
    let byID = Dictionary(uniqueKeysWithValues: try sourceExercises().map { ($0.id, $0) })
    for start in byID.values {
        var seen: Set<String> = [start.id]
        var next = link(start)
        while let id = next {
            guard seen.insert(id).inserted else {
                Issue.record("chain from \(start.id) loops at \(id)")
                break
            }
            next = byID[id].flatMap(link)
        }
    }
}

@Test func bundleHasDefaultProgramAndOutlinesIt() throws {
    let content = try ContentBundle.bundled()
    let program = try #require(content.defaultProgram)
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = try #require(TimeZone(identifier: "Asia/Ho_Chi_Minh"))
    let start = try #require(calendar.date(from: DateComponents(year: 2026, month: 12, day: 7)))
    var prefs = TrainingPreferences.defaults
    prefs.equipment = []
    let first = try #require(
        try ProgramEngine().schedule(
            program: program, preferences: prefs, startDate: start, calendar: calendar
        ).first)
    let outline = try content.outline(for: first, program: program, preferences: prefs)
    guard case .strength(let exercises, _) = outline.main else {
        Issue.record("expected strength")
        return
    }
    // No equipment: nothing that needs a dumbbell or band.
    #expect(!exercises.isEmpty)
    #expect(
        exercises.allSatisfy { content.exercises.canDo($0.exerciseID, with: []) })
}

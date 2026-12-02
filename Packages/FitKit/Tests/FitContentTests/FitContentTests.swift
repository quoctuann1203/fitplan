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
    easier: String? = nil, formatVersion: Int = 1, videoJSON: String? = nil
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
           "easier": \(easierJSON), "harder": null,
           "media": {"start": "push-up_start.png", "end": "push-up_end.png"}\(video)}
        ]}
        """.utf8)
}

@Test func bundledCatalogLoads() throws {
    let catalog = try ExerciseCatalog.bundled()
    #expect(catalog.exercises.allSatisfy { $0.reviewed })
    for exercise in catalog.exercises {
        #expect(catalog.frameURLs(for: exercise).count == 2)
    }
}

@Test func catalogDecodesAndResolvesLinks() throws {
    let catalog = try ExerciseCatalog(data: fixture(easier: "knee-push-up"))
    let pushUp = try #require(catalog.exercise(id: "push-up"))
    #expect(pushUp.pattern == .pushHorizontal)
    #expect(pushUp.measure == .reps)
    #expect(catalog.easier(than: pushUp) == nil)  // not in catalog
    #expect(catalog.frameURLs(for: pushUp).isEmpty)
}

@Test func videoIsOptional() throws {
    let catalog = try ExerciseCatalog(data: fixture())
    #expect(catalog.exercise(id: "push-up")?.video == nil)
}

@Test func videoDecodesAndClips() throws {
    let catalog = try ExerciseCatalog(
        data: fixture(
            videoJSON:
                #"{"youtube": "https://youtu.be/IODxDxX7oi4?t=12", "end": 60, "credit": "Calisthenicmovement"}"#
        ))
    let video = try #require(catalog.exercise(id: "push-up")?.video)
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
    #expect(catalog.exercise(id: "push-up")?.video?.youTubeVideo?.startSeconds == 5)
}

@Test func invalidVideoLinkGivesNoVideo() throws {
    let catalog = try ExerciseCatalog(
        data: fixture(videoJSON: #"{"youtube": "https://vimeo.com/123", "credit": "x"}"#))
    #expect(catalog.exercise(id: "push-up")?.video?.youTubeVideo == nil)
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
        if let video = exercise.video {
            #expect(video.youTubeVideo != nil, "\(exercise.id) video link")
            #expect(!video.credit.isEmpty, "\(exercise.id) video credit")
        }
        for name in [exercise.media.start, exercise.media.end] {
            let url = contentDirectory.appendingPathComponent("media").appendingPathComponent(name)
            #expect(FileManager.default.fileExists(atPath: url.path), "\(name) missing")
        }
    }
}

@Test func everySourceExerciseHasADistinctVideo() throws {
    let ids = try sourceExercises().compactMap { $0.video?.youTubeVideo?.id }
    #expect(ids.count == 25)
    #expect(Set(ids).count == ids.count)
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

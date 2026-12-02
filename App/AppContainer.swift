import FitContent
import FitData
import Foundation
import SwiftData

/// App-wide dependencies, built once at launch.
@MainActor
final class AppContainer {
    let modelContainer: ModelContainer
    /// Bundled exercises and programs; a failure is shown as an error state in the tabs.
    let content: Result<ContentBundle, Error>

    init(inMemory: Bool = false) {
        content = Result { try ContentBundle.bundled() }
        #if DEBUG
            if let sample = SampleProgramLaunch.mode {
                modelContainer = SampleData.makePreviewContainer(
                    program: try? content.get().defaultProgram, trainsToday: sample != "rest")
                return
            }
        #endif
        do {
            modelContainer = try makeContainer(inMemory: inMemory)
        } catch {
            // No recovery path yet: a store that cannot open or migrate is a programming error.
            fatalError("Could not open the FitPlan store: \(error)")
        }
    }
}

#if DEBUG
    /// DEBUG launch hook: `-sampleProgram today|rest` runs on an in-memory store with the
    /// reference user in week 2 of the program, with (`today`) or without (`rest`) a session
    /// today, a skipped and some completed sessions. Nothing is written to the real store.
    enum SampleProgramLaunch {
        static var mode: String? { UserDefaults.standard.string(forKey: "sampleProgram") }
    }
#endif

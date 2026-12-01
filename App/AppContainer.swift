import FitData
import SwiftData

/// App-wide dependencies, built once at launch.
@MainActor
final class AppContainer {
    let modelContainer: ModelContainer

    init(inMemory: Bool = false) {
        do {
            modelContainer = try makeContainer(inMemory: inMemory)
        } catch {
            // No recovery path yet: a store that cannot open or migrate is a programming error.
            fatalError("Could not open the FitPlan store: \(error)")
        }
    }
}

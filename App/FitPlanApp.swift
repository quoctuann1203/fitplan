import SwiftData
import SwiftUI

@main
struct FitPlanApp: App {
    private let container = AppContainer()

    var body: some Scene {
        WindowGroup {
            RootTabView(content: container.content)
        }
        .modelContainer(container.modelContainer)
    }
}

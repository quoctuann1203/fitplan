import SwiftUI

/// Root view of the Workout feature — the only public symbol of this module.
public struct WorkoutRootView: View {
    public init() {}

    public var body: some View {
        ContentUnavailableView("Workout", systemImage: "hammer")
    }
}

import SwiftUI

/// Root view of the Schedule feature — the only public symbol of this module.
public struct ScheduleRootView: View {
    public init() {}

    public var body: some View {
        ContentUnavailableView("Schedule", systemImage: "hammer")
    }
}

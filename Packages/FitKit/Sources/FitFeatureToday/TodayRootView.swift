import SwiftUI

/// Root view of the Today feature — the only public symbol of this module.
public struct TodayRootView: View {
    public init() {}

    public var body: some View {
        ContentUnavailableView("Today", systemImage: "hammer")
    }
}

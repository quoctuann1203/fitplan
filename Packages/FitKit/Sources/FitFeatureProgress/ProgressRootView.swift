import SwiftUI

/// Root view of the Progress feature — the only public symbol of this module.
public struct ProgressRootView: View {
    public init() {}

    public var body: some View {
        ContentUnavailableView("Progress", systemImage: "hammer")
    }
}

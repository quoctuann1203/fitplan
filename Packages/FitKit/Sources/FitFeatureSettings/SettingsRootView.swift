import SwiftUI

/// Root view of the Settings feature — the only public symbol of this module.
public struct SettingsRootView: View {
    public init() {}

    public var body: some View {
        ContentUnavailableView("Settings", systemImage: "hammer")
    }
}

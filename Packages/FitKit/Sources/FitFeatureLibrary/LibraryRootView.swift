import SwiftUI

/// Root view of the Library feature — the only public symbol of this module.
public struct LibraryRootView: View {
    public init() {}

    public var body: some View {
        ContentUnavailableView("Library", systemImage: "hammer")
    }
}

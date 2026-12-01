import SwiftUI

/// Root view of the Onboarding feature — the only public symbol of this module.
public struct OnboardingRootView: View {
    public init() {}

    public var body: some View {
        ContentUnavailableView("Onboarding", systemImage: "hammer")
    }
}

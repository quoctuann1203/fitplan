// Mẫu: thanh tab gốc (4 tab cố định). Các tab chưa làm dùng mẫu A với FitEmptyState.
import FitData
import FitDesign
import FitFeatureOnboarding
import FitFeatureSettings
import SwiftData
import SwiftUI

struct RootTabView: View {
    enum Tab: Hashable { case today, schedule, progress, settings }

    @State private var tab: Tab = {
        #if DEBUG
            if DesignGalleryLaunch.section != nil { return .settings }
        #endif
        return .today
    }()

    @Query private var profiles: [UserProfile]

    /// Onboarding covers the app until a profile exists. DEBUG launch arguments can force it
    /// (`-onboardingPreviewStep`) or skip it (`-designGallerySection`).
    private var needsOnboarding: Bool {
        #if DEBUG
            if OnboardingDebugLaunch.step != nil { return true }
            if DesignGalleryLaunch.section != nil { return false }
        #endif
        return profiles.isEmpty
    }

    var body: some View {
        TabView(selection: $tab) {
            ComingSoonTab(
                title: "Hôm nay", systemImage: FitIcon.today,
                message: "Buổi tập hôm nay sẽ hiện ở đây, kèm video hướng dẫn từng động tác."
            )
            .tabItem { Label("Hôm nay", systemImage: FitIcon.today) }
            .tag(Tab.today)
            ComingSoonTab(
                title: "Lịch", systemImage: FitIcon.schedule,
                message: "Lịch 12 tuần theo những ngày bạn đã chọn sẽ hiện ở đây."
            )
            .tabItem { Label("Lịch", systemImage: FitIcon.schedule) }
            .tag(Tab.schedule)
            ComingSoonTab(
                title: "Tiến trình", systemImage: FitIcon.progress,
                message: "Biểu đồ vòng eo, cân nặng và % mỡ so với số đo đầu vào sẽ hiện ở đây."
            )
            .tabItem { Label("Tiến trình", systemImage: FitIcon.progress) }
            .tag(Tab.progress)
            SettingsRootView()
                .tabItem { Label("Cài đặt", systemImage: FitIcon.settings) }
                .tag(Tab.settings)
        }
        .tint(FitColor.accent)
        .fullScreenCover(isPresented: .constant(needsOnboarding)) {
            OnboardingRootView()
        }
    }
}

/// Placeholder for tabs whose feature is not built yet.
private struct ComingSoonTab: View {
    let title: String
    let systemImage: String
    let message: String

    var body: some View {
        NavigationStack {
            FitEmptyState("Sắp có", systemImage: systemImage, message: message)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(FitColor.background)
                .navigationTitle(title)
        }
    }
}

#Preview("Onboarding (chưa có hồ sơ)") {
    RootTabView().modelContainer(try! makeContainer(inMemory: true))  // Preview only.
}
#Preview("Light") {
    RootTabView().modelContainer(SampleData.makePreviewContainer())
}
#Preview("Dark") {
    RootTabView().modelContainer(SampleData.makePreviewContainer()).preferredColorScheme(.dark)
}
#Preview("A11y 3") {
    RootTabView().modelContainer(SampleData.makePreviewContainer())
        .dynamicTypeSize(.accessibility3)
}

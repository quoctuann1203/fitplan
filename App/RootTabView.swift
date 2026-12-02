// Mẫu: thanh tab gốc (4 tab cố định). Các tab chưa làm dùng mẫu A với FitEmptyState.
import FitData
import FitDesign
import FitFeatureSettings
import SwiftUI

struct RootTabView: View {
    enum Tab: Hashable { case today, schedule, progress, settings }

    @State private var tab: Tab = {
        #if DEBUG
            if DesignGalleryLaunch.section != nil { return .settings }
        #endif
        return .today
    }()

    var body: some View {
        TabView(selection: $tab) {
            ComingSoonTab(title: "Hôm nay", systemImage: FitIcon.today)
                .tabItem { Label("Hôm nay", systemImage: FitIcon.today) }
                .tag(Tab.today)
            ComingSoonTab(title: "Lịch", systemImage: FitIcon.schedule)
                .tabItem { Label("Lịch", systemImage: FitIcon.schedule) }
                .tag(Tab.schedule)
            ComingSoonTab(title: "Tiến trình", systemImage: FitIcon.progress)
                .tabItem { Label("Tiến trình", systemImage: FitIcon.progress) }
                .tag(Tab.progress)
            SettingsRootView()
                .tabItem { Label("Cài đặt", systemImage: FitIcon.settings) }
                .tag(Tab.settings)
        }
        .tint(FitColor.accent)
    }
}

/// Placeholder for tabs whose feature is not built yet.
private struct ComingSoonTab: View {
    let title: String
    let systemImage: String

    var body: some View {
        NavigationStack {
            FitEmptyState(title, systemImage: systemImage, message: "Tính năng này sắp có.")
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(FitColor.background)
                .navigationTitle(title)
        }
    }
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

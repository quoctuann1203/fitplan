import FitData
import SwiftUI

struct RootTabView: View {
    var body: some View {
        TabView {
            placeholder("Hôm nay", systemImage: "figure.strengthtraining.traditional")
                .tabItem { Label("Hôm nay", systemImage: "figure.strengthtraining.traditional") }
            placeholder("Lịch", systemImage: "calendar")
                .tabItem { Label("Lịch", systemImage: "calendar") }
            placeholder("Tiến trình", systemImage: "chart.line.uptrend.xyaxis")
                .tabItem { Label("Tiến trình", systemImage: "chart.line.uptrend.xyaxis") }
            placeholder("Cài đặt", systemImage: "gearshape")
                .tabItem { Label("Cài đặt", systemImage: "gearshape") }
        }
    }

    private func placeholder(_ title: String, systemImage: String) -> some View {
        NavigationStack {
            ContentUnavailableView(
                title, systemImage: systemImage,
                description: Text("Sắp có")
            )
            .navigationTitle(title)
        }
    }
}

#Preview {
    RootTabView()
        .modelContainer(SampleData.makePreviewContainer())
}

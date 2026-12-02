// Mẫu: B (Danh sách) — tab Cài đặt: NavigationStack, List insetGrouped, large title.
import FitDesign
import SwiftUI

/// Root view of the Settings feature — the only public symbol of this module.
public struct SettingsRootView: View {
    @State private var path: [Route]

    public init() {
        #if DEBUG
            _path = State(initialValue: DesignGalleryLaunch.section == nil ? [] : [.designGallery])
        #else
            _path = State(initialValue: [])
        #endif
    }

    public var body: some View {
        NavigationStack(path: $path) {
            content
                .navigationTitle("Cài đặt")
                .navigationDestination(for: Route.self) { route in
                    switch route {
                    case .designGallery:
                        #if DEBUG
                            DesignGallery()
                        #else
                            EmptyView()
                        #endif
                    }
                }
        }
    }

    @ViewBuilder private var content: some View {
        #if DEBUG
            List {
                Section {
                    NavigationLink(value: Route.designGallery) {
                        Label("Design Gallery", systemImage: FitIcon.designGallery)
                    }
                } header: {
                    Text("Nhà phát triển")
                } footer: {
                    Text("Chỉ có trong bản DEBUG.")
                }
            }
            #if os(iOS)
                .listStyle(.insetGrouped)
            #endif
        #else
            FitEmptyState(
                "Chưa có cài đặt", systemImage: FitIcon.settings,
                message: "Nhắc tập và hồ sơ sẽ có ở đây."
            )
            .background(FitColor.background)
        #endif
    }
}

private enum Route: Hashable {
    case designGallery
}

#Preview("Light") { SettingsRootView() }
#Preview("Dark") { SettingsRootView().preferredColorScheme(.dark) }
#Preview("A11y 3") { SettingsRootView().dynamicTypeSize(.accessibility3) }

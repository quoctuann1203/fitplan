// Mẫu: thanh tab gốc (4 tab cố định). Các tab chưa làm dùng mẫu A với FitEmptyState.
// App ghép điều hướng giữa các Feature: Hôm nay / Lịch → chi tiết buổi (Workout) → động tác
// (Library); Thư viện mở từ tab Lịch. Không có tab Thư viện.
import FitContent
import FitData
import FitDesign
import FitFeatureLibrary
import FitFeatureOnboarding
import FitFeatureSchedule
import FitFeatureSettings
import FitFeatureToday
import FitFeatureWorkout
import SwiftData
import SwiftUI

struct RootTabView: View {
    enum Tab: Hashable { case today, schedule, progress, settings }

    @State private var content: Result<ContentBundle, Error>
    @Environment(\.modelContext) private var modelContext

    init(content: Result<ContentBundle, Error>) {
        _content = State(initialValue: content)
    }

    @State private var tab: Tab = {
        #if DEBUG
            if DesignGalleryLaunch.section != nil { return .settings }
            if let tab = StartTabLaunch.tab { return tab }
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
            withContent(title: "Hôm nay") { content in
                TodayRootView(content: content) { workout(id: $0, content: content) }
            }
            .tabItem { Label("Hôm nay", systemImage: FitIcon.today) }
            .tag(Tab.today)
            withContent(title: "Lịch") { content in
                ScheduleRootView(
                    content: content, workoutDestination: { workout(id: $0, content: content) },
                    libraryDestination: { AnyView(LibraryRootView(content: content)) })
            }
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
        .task(id: profiles.first?.id) { ensureEnrollment() }
    }

    // MARK: Composition

    /// Session detail; its exercise rows push the Library's exercise detail.
    private func workout(id: UUID, content: ContentBundle) -> AnyView {
        AnyView(
            WorkoutRootView(workoutID: id, content: content) { exerciseID in
                AnyView(LibraryRootView(content: content, exerciseID: exerciseID))
            })
    }

    /// The tab's feature, or an error state with retry when the bundled content did not load.
    @ViewBuilder
    private func withContent(
        title: String, @ViewBuilder _ build: (ContentBundle) -> some View
    ) -> some View {
        switch content {
        case .success(let bundle):
            build(bundle)
        case .failure:
            NavigationStack {
                FitErrorState(
                    "Không đọc được nội dung bài tập",
                    message: "Dữ liệu bài tập trong app bị lỗi. Bạn thử lại nhé."
                ) {
                    content = Result { try ContentBundle.bundled() }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(FitColor.background)
                .navigationTitle(title)
            }
        }
    }

    /// A profile without a program (just finished onboarding, or created before programs
    /// existed) gets the default program from its start date.
    private func ensureEnrollment() {
        guard let profile = profiles.first,
            let program = try? content.get().defaultProgram
        else { return }
        do {
            try EnrollmentRepository(context: modelContext).ensureEnrollment(
                program: program, profile: profile, now: .now, calendar: .current)
        } catch {
            // Invalid saved preferences: Today and Lịch show their empty state instead.
            assertionFailure("Could not create the program schedule: \(error)")
        }
    }
}

#if DEBUG
    /// DEBUG launch hook: `-startTab today|schedule|progress|settings` opens that tab, so
    /// `scripts/ui_snapshots.sh` can screenshot each tab without tapping.
    enum StartTabLaunch {
        static var tab: RootTabView.Tab? {
            switch UserDefaults.standard.string(forKey: "startTab") {
            case "today": .today
            case "schedule": .schedule
            case "progress": .progress
            case "settings": .settings
            default: nil
            }
        }
    }
#endif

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

private let previewContent = Result { try ContentBundle.bundled() }

#Preview("Onboarding (chưa có hồ sơ)") {
    // Preview only.
    RootTabView(content: previewContent).modelContainer(try! makeContainer(inMemory: true))
}
#Preview("Light") {
    RootTabView(content: previewContent).modelContainer(SampleData.makePreviewContainer())
}
#Preview("Dark") {
    RootTabView(content: previewContent).modelContainer(SampleData.makePreviewContainer())
        .preferredColorScheme(.dark)
}
#Preview("A11y 3") {
    RootTabView(content: previewContent).modelContainer(SampleData.makePreviewContainer())
        .dynamicTypeSize(.accessibility3)
}

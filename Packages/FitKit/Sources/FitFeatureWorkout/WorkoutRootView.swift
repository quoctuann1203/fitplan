// Mẫu: C (Chi tiết) — chi tiết buổi tập, push từ Hôm nay hoặc Lịch.
// Thứ tự: thẻ buổi (thời lượng, số bài, chip) → ghi chú giảm tải → khởi động → bài chính → thả lỏng.
// BottomActionBar "Bắt đầu" mở Workout Player (mẫu E); xong buổi → màn hoàn thành + gợi ý ăn.
import FitContent
import FitCore
import FitData
import FitDesign
import SwiftData
import SwiftUI

/// Root view of the Workout feature — the only public symbol of this module.
/// Shows one scheduled session. Push it inside a `NavigationStack`.
public struct WorkoutRootView: View {
    private let content: ContentBundle
    private let exerciseDestination: (String) -> AnyView
    @Query private var workouts: [ScheduledWorkout]
    @Query(sort: \UserProfile.createdAt) private var profiles: [UserProfile]
    @Query(sort: \BodyMeasurement.date, order: .reverse) private var measurements: [BodyMeasurement]

    /// - Parameters:
    ///   - workoutID: `ScheduledWorkout.id`.
    ///   - exerciseDestination: the exercise detail to push for an exercise id (the App passes
    ///     the Library's detail, since features do not import each other).
    public init(
        workoutID: UUID, content: ContentBundle,
        exerciseDestination: @escaping (String) -> AnyView
    ) {
        self.content = content
        self.exerciseDestination = exerciseDestination
        _workouts = Query(filter: #Predicate<ScheduledWorkout> { $0.id == workoutID })
    }

    public var body: some View {
        Group {
            if let workout = workouts.first,
                let program = workout.enrollment.flatMap({
                    content.programs.program(id: $0.programID)
                })
            {
                WorkoutDetailView(
                    workout: workout, program: program, content: content,
                    preferences: profiles.first?.preferences ?? .defaults,
                    nutrition: nutrition, profile: profiles.first,
                    exerciseDestination: exerciseDestination)
            } else {
                FitEmptyState(
                    "Không tìm thấy buổi tập", systemImage: FitIcon.schedule,
                    message: "Buổi tập này không còn trong lịch của bạn."
                )
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(FitColor.background)
                .navigationTitle("Buổi tập")
                #if os(iOS)
                    .navigationBarTitleDisplayMode(.inline)
                #endif
            }
        }
    }
}

extension WorkoutRootView {
    /// Latest weight, and the full report when the profile and measurement allow it.
    fileprivate var nutrition: NutritionInputs? {
        guard let latest = measurements.first else { return nil }
        let report = profiles.first.flatMap { profile in
            try? BaselineReport(
                metrics: BodyMetrics(
                    sex: profile.sex,
                    ageYears: profile.ageYears(at: .now, calendar: .current),
                    weightKg: latest.weightKg, heightCm: profile.heightCm,
                    waistCm: latest.waistCm, neckCm: latest.neckCm, hipCm: latest.hipCm))
        }
        return NutritionInputs(weightKg: latest.weightKg, report: report)
    }
}

#if DEBUG
    private struct WorkoutSample: View {
        let container: ModelContainer
        let content: ContentBundle
        let workoutID: UUID

        @MainActor init(week: Int = 2, session: Int = 1, minutes: Int = 45) {
            content = try! ContentBundle.bundled()  // Preview only.
            container = SampleData.makePreviewContainer(program: content.defaultProgram)
            let context = container.mainContext
            let profile = try! ProfileRepository(context: context).current()!  // Preview only.
            var prefs = profile.preferences
            prefs.sessionMinutes = minutes
            profile.preferences = prefs
            let enrollment = try! EnrollmentRepository(context: context).active()!  // Preview only.
            workoutID =
                enrollment.sortedWorkouts.first { $0.week == week && $0.sessionInWeek == session }!
                .id
        }

        var body: some View {
            NavigationStack {
                WorkoutRootView(workoutID: workoutID, content: content) { id in
                    AnyView(Text(id))
                }
            }
            .modelContainer(container)
        }
    }

    #Preview("Light") { WorkoutSample() }
    #Preview("Dark · Deload") { WorkoutSample(week: 4, session: 1).preferredColorScheme(.dark) }
    #Preview("A11y 3") { WorkoutSample().dynamicTypeSize(.accessibility3) }
    #Preview("Kiểm tra") { WorkoutSample(week: 4, session: 3) }
#endif

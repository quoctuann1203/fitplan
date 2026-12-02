// Mẫu: B (Danh sách) — tab Lịch: NavigationStack, large title, List insetGrouped,
// mỗi tuần chương trình một section, hàng WorkoutRow có chip trạng thái / Deload / Test.
// Mở thẳng ở tuần hiện tại. Toolbar có nút mở Thư viện (push trong stack của tab này).
import FitContent
import FitCore
import FitData
import FitDesign
import SwiftData
import SwiftUI

/// Root view of the Schedule feature — the only public symbol of this module.
public struct ScheduleRootView: View {
    private let content: ContentBundle
    private let workoutDestination: (UUID) -> AnyView
    private let libraryDestination: () -> AnyView
    @Query(
        filter: #Predicate<Enrollment> { $0.statusRaw == "active" },
        sort: \Enrollment.createdAt, order: .reverse)
    private var enrollments: [Enrollment]

    /// - Parameters:
    ///   - workoutDestination: session detail to push for a `ScheduledWorkout.id`.
    ///   - libraryDestination: the exercise library, pushed from the toolbar.
    public init(
        content: ContentBundle, workoutDestination: @escaping (UUID) -> AnyView,
        libraryDestination: @escaping () -> AnyView
    ) {
        self.content = content
        self.workoutDestination = workoutDestination
        self.libraryDestination = libraryDestination
    }

    public var body: some View {
        NavigationStack {
            Group {
                if let enrollment = enrollments.first,
                    let program = content.programs.program(id: enrollment.programID)
                {
                    ScheduleList(
                        enrollment: enrollment, program: program, catalog: content.exercises,
                        workoutDestination: workoutDestination)
                } else {
                    FitEmptyState(
                        "Chưa có lịch tập", systemImage: FitIcon.schedule,
                        message: "Lịch 12 tuần sẽ hiện ở đây khi bạn bắt đầu chương trình."
                    )
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(FitColor.background)
                }
            }
            .navigationTitle("Lịch")
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    NavigationLink {
                        libraryDestination()
                    } label: {
                        Label("Thư viện", systemImage: FitIcon.library)
                    }
                }
            }
        }
    }
}

private struct ScheduleList: View {
    let enrollment: Enrollment
    let program: ProgramDefinition
    let catalog: ExerciseCatalog
    let workoutDestination: (UUID) -> AnyView

    private let calendar = Calendar.current
    @State private var didScroll = false

    var body: some View {
        let today = Date.now
        let currentWeek = enrollment.week(containing: today, calendar: calendar)
        let weeks = Dictionary(grouping: enrollment.sortedWorkouts, by: \.week)
        ScrollViewReader { proxy in
            List {
                ForEach(weeks.keys.sorted(), id: \.self) { week in
                    Section {
                        ForEach(weeks[week] ?? []) { workout in
                            NavigationLink {
                                workoutDestination(workout.id)
                            } label: {
                                row(workout, today: today)
                            }
                        }
                    } header: {
                        Text(header(week: week, current: week == currentWeek))
                    }
                }
            }
            #if os(iOS)
                .listStyle(.insetGrouped)
            #endif
            .task {
                // Open at this week once; week 1 is already at the top (keeps the large title).
                // Scrolling a section header to the top hides it under the navigation bar, so
                // bring last week's final session to the top: this week's header sits below it.
                guard !didScroll, let last = weeks[currentWeek - 1]?.last else { return }
                didScroll = true
                proxy.scrollTo(last.id, anchor: .top)
            }
        }
    }

    private func header(week: Int, current: Bool) -> String {
        let phase = program.week(week).flatMap { program.phase(id: $0.phase) }?.name
        let parts = [FitFormat.week(week, of: program.weeks), phase, current ? "Tuần này" : nil]
        return parts.compactMap { $0 }.joined(separator: " · ")
    }

    /// Names of the test exercises: "Push-Up, Bodyweight Squat, Plank, Inverted Table Row".
    private var testDetail: String {
        program.test.items.map { catalog.exercise(id: $0.exercise)?.name ?? $0.exercise }
            .joined(separator: ", ")
    }

    private func row(_ workout: ScheduledWorkout, today: Date) -> some View {
        var chips: [FitChip.Kind] = []
        switch workout.progress(today: today, calendar: calendar) {
        case .completed: chips.append(.completed)
        case .missed: chips.append(.missed)
        case .planned: break
        }
        if workout.deload { chips.append(.deload) }
        if workout.test != nil { chips.append(.fitnessTest) }
        let template = program.template(id: workout.templateID)
        return WorkoutRow(
            title: program.title(for: workout.planned),
            dateText: FitFormat.day(workout.date, calendar: calendar),
            detail: workout.test == nil ? template?.focus : testDetail,
            chips: chips,
            isToday: calendar.isDate(workout.date, inSameDayAs: today))
    }
}

#if DEBUG
    private struct ScheduleSample: View {
        var hasProgram = true
        let content = try! ContentBundle.bundled()  // Preview only.

        var body: some View {
            ScheduleRootView(
                content: content, workoutDestination: { AnyView(Text($0.uuidString)) },
                libraryDestination: { AnyView(Text("Thư viện")) }
            )
            .modelContainer(
                SampleData.makePreviewContainer(program: hasProgram ? content.defaultProgram : nil))
        }
    }

    #Preview("Light") { ScheduleSample() }
    #Preview("Dark") { ScheduleSample().preferredColorScheme(.dark) }
    #Preview("A11y 3") { ScheduleSample().dynamicTypeSize(.accessibility3) }
    #Preview("Rỗng") { ScheduleSample(hasProgram: false) }
#endif

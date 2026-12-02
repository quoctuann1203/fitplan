// Tab Lịch: NavigationStack, large title, chọn chế độ xem (segmented) dưới thanh điều hướng.
// - Lộ trình (mẫu A, mặc định): thẻ tóm tắt "Ngày x/84" + vòng buổi xong, rồi lưới DayCell
//   7 ô/tuần × 12 tuần. Ô có buổi → chi tiết buổi; ngày nghỉ không bấm được.
// - Danh sách (mẫu B): List insetGrouped, mỗi tuần một section, WorkoutRow có chip.
// Cả hai mở ở tuần hiện tại. Toolbar có nút mở Thư viện (push trong stack của tab này).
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
    @State private var mode: Mode = .grid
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
                    Group {
                        switch mode {
                        case .grid:
                            ProgramGrid(
                                enrollment: enrollment, program: program,
                                workoutDestination: workoutDestination)
                        case .list:
                            ScheduleList(
                                enrollment: enrollment, program: program,
                                catalog: content.exercises,
                                workoutDestination: workoutDestination)
                        }
                    }
                    .safeAreaInset(edge: .top, spacing: 0) { modePicker }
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

extension ScheduleRootView {
    enum Mode: Hashable { case grid, list }

    private var modePicker: some View {
        Picker("Chế độ xem", selection: $mode) {
            Text("Lộ trình").tag(Mode.grid)
            Text("Danh sách").tag(Mode.list)
        }
        .pickerStyle(.segmented)
        .padding(.horizontal, FitSpacing.l)
        .padding(.bottom, FitSpacing.s)
        .frame(maxWidth: .infinity)
        .background(FitColor.background)
    }
}

/// Day 1…84: a summary card, then one row of seven `DayCell`s per program week.
private struct ProgramGrid: View {
    let enrollment: Enrollment
    let program: ProgramDefinition
    let workoutDestination: (UUID) -> AnyView

    private let calendar = Calendar.current
    @State private var didScroll = false

    var body: some View {
        let today = Date.now
        let days = enrollment.programDays(calendar: calendar)
        let weeks = Dictionary(grouping: days, by: \.week)
        let currentWeek = enrollment.week(containing: today, calendar: calendar)
        ScrollViewReader { proxy in
            FitScreen {
                summary(today: today)
                ForEach(weeks.keys.sorted(), id: \.self) { week in
                    weekRow(
                        week, days: weeks[week] ?? [], today: today, current: week == currentWeek
                    )
                    .id(week)
                }
            }
            .task {
                // Open at this week once, with the week before it on top for context.
                guard !didScroll, currentWeek > 2 else { return }
                didScroll = true
                proxy.scrollTo(currentWeek - 1, anchor: .top)
            }
        }
    }

    // MARK: Summary

    private func summary(today: Date) -> some View {
        let workouts = enrollment.workouts
        let done = workouts.filter { $0.status == .completed }.count
        let left = workouts.filter { $0.status == .planned }.count
        let start = calendar.startOfDay(for: enrollment.startDate)
        let day = enrollment.dayNumber(of: today, calendar: calendar)
        let week = enrollment.week(containing: today, calendar: calendar)
        let phase = program.week(week).flatMap { program.phase(id: $0.phase) }
        let status: String =
            if today < start {
                "Bắt đầu \(FitFormat.day(start, calendar: calendar))"
            } else if left == 0 {
                "Đã xong lộ trình"
            } else {
                "Còn \(FitFormat.integer(left)) buổi"
            }
        return FitCard {
            ViewThatFits(in: .horizontal) {
                HStack(spacing: FitSpacing.l) {
                    ring(done, of: workouts.count)
                    summaryText(day: day, week: week, phase: phase, status: status)
                }
                VStack(alignment: .leading, spacing: FitSpacing.m) {
                    ring(done, of: workouts.count)
                    summaryText(day: day, week: week, phase: phase, status: status)
                }
            }
        }
    }

    private func ring(_ done: Int, of total: Int) -> some View {
        ProgressRing(
            progress: total == 0 ? 0 : Double(done) / Double(total),
            value: FitFormat.fraction(done, of: total), caption: "buổi",
            accessibilityLabel: "Buổi tập đã xong trong lộ trình")
    }

    private func summaryText(
        day: Int, week: Int, phase: ProgramDefinition.Phase?, status: String
    ) -> some View {
        VStack(alignment: .leading, spacing: FitSpacing.xs) {
            Text(FitFormat.programDay(day, of: enrollment.dayCount))
                .font(FitFont.metricValue)
                .foregroundStyle(FitColor.textPrimary)
            Text(
                [FitFormat.week(week, of: program.weeks), phase?.name].compactMap { $0 }
                    .joined(separator: " · ")
            )
            .font(FitFont.body)
            .foregroundStyle(FitColor.textSecondary)
            Text(status)
                .font(FitFont.caption)
                .foregroundStyle(FitColor.textSecondary)
        }
    }

    // MARK: Weeks

    private func weekRow(_ week: Int, days: [ProgramDay], today: Date, current: Bool)
        -> some View
    {
        let phase = program.week(week).flatMap { program.phase(id: $0.phase) }?.name
        let title = [FitFormat.week(week, of: program.weeks), phase, current ? "Tuần này" : nil]
            .compactMap { $0 }.joined(separator: " · ")
        return VStack(alignment: .leading, spacing: FitSpacing.s) {
            // Title and Deload chip side by side; stacked when large text no longer fits.
            ViewThatFits(in: .horizontal) {
                HStack(spacing: FitSpacing.s) { weekHeader(title, week: week, current: current) }
                VStack(alignment: .leading, spacing: FitSpacing.xs) {
                    weekHeader(title, week: week, current: current)
                }
            }
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(.isHeader)
            HStack(spacing: FitSpacing.xs) {
                ForEach(days) { day in cell(day, today: today) }
            }
        }
        .padding(.top, FitSpacing.s)
    }

    @ViewBuilder private func weekHeader(_ title: String, week: Int, current: Bool) -> some View {
        Text(title)
            .font(FitFont.caption.weight(current ? .semibold : .regular))
            .foregroundStyle(current ? FitColor.accent : FitColor.textSecondary)
        if program.week(week)?.kind == .deload { FitChip(.deload).fixedSize() }
    }

    @ViewBuilder private func cell(_ day: ProgramDay, today: Date) -> some View {
        let isToday = calendar.isDate(day.date, inSameDayAs: today)
        if let workout = day.workout {
            NavigationLink {
                workoutDestination(workout.id)
            } label: {
                DayCell(number: day.number, status: status(workout, today: today), isToday: isToday)
            }
            .buttonStyle(.plain)
            .accessibilityHint(program.title(for: workout.planned))
        } else {
            DayCell(number: day.number, status: .rest, isToday: isToday)
        }
    }

    private func status(_ workout: ScheduledWorkout, today: Date) -> DayCell.Status {
        switch workout.progress(today: today, calendar: calendar) {
        case .completed: .completed
        case .missed: .missed
        case .planned: workout.test != nil ? .test : .planned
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

// Mẫu: A (Tab gốc dạng thẻ) — tab Hôm nay: NavigationStack, large title, FitScreen.
// Thứ tự: thẻ tuần (ProgressRing buổi xong / tổng buổi tuần chương trình, "Tuần x/12", giai đoạn)
// → buổi hôm nay (WorkoutCard) hoặc ngày nghỉ (FitEmptyState + gợi ý đi bộ / giãn cơ, buổi tiếp theo).
// Nút chính "Bắt đầu" trong BottomActionBar, chỉ khi hôm nay có buổi; tạm thời mở chi tiết buổi.
import FitContent
import FitCore
import FitData
import FitDesign
import SwiftData
import SwiftUI

/// Root view of the Today feature — the only public symbol of this module.
public struct TodayRootView: View {
    private let content: ContentBundle
    private let workoutDestination: (UUID) -> AnyView
    @Query(
        filter: #Predicate<Enrollment> { $0.statusRaw == "active" },
        sort: \Enrollment.createdAt, order: .reverse)
    private var enrollments: [Enrollment]
    @Query(sort: \UserProfile.createdAt) private var profiles: [UserProfile]

    /// - Parameter workoutDestination: session detail to push for a `ScheduledWorkout.id`.
    public init(content: ContentBundle, workoutDestination: @escaping (UUID) -> AnyView) {
        self.content = content
        self.workoutDestination = workoutDestination
    }

    public var body: some View {
        NavigationStack {
            Group {
                if let enrollment = enrollments.first,
                    let program = content.programs.program(id: enrollment.programID)
                {
                    TodayContent(
                        enrollment: enrollment, program: program, content: content,
                        preferences: profiles.first?.preferences ?? .defaults,
                        workoutDestination: workoutDestination)
                } else {
                    FitEmptyState(
                        "Chưa có chương trình", systemImage: FitIcon.today,
                        message: "Buổi tập hôm nay sẽ hiện ở đây khi bạn bắt đầu chương trình."
                    )
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(FitColor.background)
                }
            }
            .navigationTitle("Hôm nay")
        }
    }
}

private struct TodayContent: View {
    let enrollment: Enrollment
    let program: ProgramDefinition
    let content: ContentBundle
    let preferences: TrainingPreferences
    let workoutDestination: (UUID) -> AnyView

    @State private var opensWorkout = false
    private let calendar = Calendar.current

    var body: some View {
        let today = Date.now
        let week = enrollment.week(containing: today, calendar: calendar)
        let todays = enrollment.sortedWorkouts.filter {
            calendar.isDate($0.date, inSameDayAs: today)
        }
        let session = todays.first { $0.status == .planned } ?? todays.first
        let next = enrollment.sortedWorkouts.first {
            $0.status == .planned && $0.date > calendar.startOfDay(for: today)
        }

        FitScreen {
            weekCard(week: week, today: today)

            if let session {
                SectionHeader("Buổi hôm nay")
                card(for: session, today: today, showsDate: false)
            } else {
                restDay
                if let next {
                    SectionHeader("Buổi tiếp theo")
                    card(for: next, today: today, showsDate: true)
                }
            }
        }
        .modifier(StartBar(session: session, opensWorkout: $opensWorkout))
        .navigationDestination(isPresented: $opensWorkout) {
            if let session { workoutDestination(session.id) }
        }
    }

    // MARK: Week

    private func weekCard(week: Int, today: Date) -> some View {
        let workouts = enrollment.workouts(inWeek: week)
        let done = workouts.filter { $0.status == .completed }.count
        let phase = program.week(week).flatMap { program.phase(id: $0.phase) }
        let isDeload = program.week(week)?.kind == .deload
        return FitCard {
            ViewThatFits(in: .horizontal) {
                HStack(spacing: FitSpacing.l) {
                    weekSummary(done, workouts.count, week, phase, isDeload)
                }
                VStack(alignment: .leading, spacing: FitSpacing.m) {
                    weekSummary(done, workouts.count, week, phase, isDeload)
                }
            }
        }
    }

    @ViewBuilder private func weekSummary(
        _ done: Int, _ total: Int, _ week: Int, _ phase: ProgramDefinition.Phase?, _ isDeload: Bool
    ) -> some View {
        ProgressRing(
            progress: total == 0 ? 0 : Double(done) / Double(total),
            value: FitFormat.fraction(done, of: total), caption: "buổi",
            accessibilityLabel: "Buổi tập xong trong tuần")
        VStack(alignment: .leading, spacing: FitSpacing.xs) {
            Text(FitFormat.week(week, of: program.weeks))
                .font(FitFont.metricValue)
                .foregroundStyle(FitColor.textPrimary)
                .contentTransition(.numericText())
            if let phase {
                Text("Giai đoạn \(phase.name)")
                    .font(FitFont.body)
                    .foregroundStyle(FitColor.textSecondary)
            }
            if isDeload { FitChip(.deload) }
        }
    }

    // MARK: Session

    private func card(for workout: ScheduledWorkout, today: Date, showsDate: Bool) -> some View {
        let exerciseCount =
            (try? content.outline(
                for: workout.planned, program: program, preferences: preferences))?
            .exerciseCount ?? 0
        return NavigationLink {
            workoutDestination(workout.id)
        } label: {
            WorkoutCard(
                title: program.title(for: workout.planned),
                dateText: showsDate ? FitFormat.day(workout.date, calendar: calendar) : nil,
                minutes: preferences.sessionMinutes, exerciseCount: exerciseCount,
                status: chip(for: workout, today: today))
        }
        .buttonStyle(.plain)
        .accessibilityHint("Mở chi tiết buổi tập")
    }

    private func chip(for workout: ScheduledWorkout, today: Date) -> FitChip.Kind? {
        switch workout.progress(today: today, calendar: calendar) {
        case .completed: return .completed
        case .missed: return .missed
        case .planned:
            if workout.test != nil { return .fitnessTest }
            return workout.deload ? .deload : nil
        }
    }

    // MARK: Rest day

    @ViewBuilder private var restDay: some View {
        FitEmptyState(
            "Hôm nay nghỉ", systemImage: FitIcon.rest,
            message: "Cơ bắp phát triển trong lúc nghỉ. Vận động nhẹ giúp hồi phục nhanh hơn.")
        FitCard {
            Label {
                Text("Đi bộ nhẹ 20–30\(FitFormat.unitSpace)phút")
            } icon: {
                Image(systemName: FitIcon.walk).foregroundStyle(FitColor.accent)
            }
            Divider()
            Label {
                Text("Giãn cơ toàn thân 10\(FitFormat.unitSpace)phút")
            } icon: {
                Image(systemName: FitIcon.stretch).foregroundStyle(FitColor.accent)
            }
        }
        .font(FitFont.body)
        .foregroundStyle(FitColor.textPrimary)
    }
}

/// "Bắt đầu" (or "Xem buổi tập" once done) in the BottomActionBar, only on a training day.
private struct StartBar: ViewModifier {
    let session: ScheduledWorkout?
    @Binding var opensWorkout: Bool

    func body(content: Content) -> some View {
        if let session {
            content.bottomActionBar(
                primary: FitAction(
                    session.status == .planned ? "Bắt đầu" : "Xem buổi tập",
                    systemImage: session.status == .planned ? FitIcon.play : nil
                ) { opensWorkout = true })
        } else {
            content
        }
    }
}

#if DEBUG
    private struct TodaySample: View {
        var hasProgram = true
        var trainsToday = true
        let content = try! ContentBundle.bundled()  // Preview only.

        var body: some View {
            TodayRootView(content: content) { AnyView(Text($0.uuidString)) }
                .modelContainer(
                    SampleData.makePreviewContainer(
                        program: hasProgram ? content.defaultProgram : nil,
                        trainsToday: trainsToday))
        }
    }

    #Preview("Light") { TodaySample() }
    #Preview("Dark") { TodaySample().preferredColorScheme(.dark) }
    #Preview("A11y 3") { TodaySample().dynamicTypeSize(.accessibility3) }
    #Preview("Ngày nghỉ") { TodaySample(trainsToday: false) }
    #Preview("Rỗng") { TodaySample(hasProgram: false) }
#endif

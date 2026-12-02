// Mẫu: C (Chi tiết) — nội dung chi tiết buổi tập: FitScreen, title inline, các nhóm bằng SectionHeader.
// Nút chính "Bắt đầu" (hoặc "Tập lại" khi đã xong) mở Workout Player (mẫu E) bằng fullScreenCover.
import FitContent
import FitCore
import FitData
import FitDesign
import SwiftData
import SwiftUI

/// Body numbers the player uses for energy and meal advice; nil when not measured yet.
struct NutritionInputs {
    let weightKg: Double
    let report: BaselineReport?
}

struct WorkoutDetailView: View {
    let workout: ScheduledWorkout
    let program: ProgramDefinition
    let content: ContentBundle
    let preferences: TrainingPreferences
    let nutrition: NutritionInputs?
    let profile: UserProfile?
    let exerciseDestination: (String) -> AnyView

    @State private var retryCount = 0
    @State private var player: PlayerSession?
    @Environment(\.modelContext) private var context
    private let calendar = Calendar.current

    private var title: String { program.title(for: workout.planned) }

    var body: some View {
        Group {
            switch Result(catching: {
                try content.outline(
                    for: workout.planned, program: program, preferences: preferences)
            }) {
            case .success(let outline):
                FitScreen { sections(outline) }
                    .bottomActionBar(
                        primary: FitAction(
                            workout.status == .completed ? "Tập lại" : "Bắt đầu",
                            systemImage: FitIcon.play
                        ) { player = session(outline) })
            case .failure:
                FitErrorState(message: "Không dựng được nội dung buổi tập này.") {
                    retryCount += 1
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(FitColor.background)
                .id(retryCount)
            }
        }
        .navigationTitle(title)
        #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            .fullScreenCover(isPresented: isPlaying) { playerView }
        #else
            .sheet(isPresented: isPlaying) { playerView }
        #endif
    }

    // MARK: Player

    private var isPlaying: Binding<Bool> {
        Binding(get: { player != nil }, set: { if !$0 { player = nil } })
    }

    @ViewBuilder private var playerView: some View {
        if let player {
            WorkoutPlayerView(session: player, content: content) { save($0) }
        }
    }

    private func session(_ outline: WorkoutOutline) -> PlayerSession {
        let steps = WorkoutSequence.steps(
            for: outline, planned: workout.planned, program: program,
            traits: { id in
                content.exercises.exercise(id: id).map {
                    ExerciseTraits(timed: $0.measure == .time, perSide: $0.perSide)
                }
            })
        let isCardio = program.template(id: workout.templateID)?.kind == .cardio
        return PlayerSession(
            title: title, steps: steps, nutrition: isCardio ? .cardio : .strength,
            weightKg: nutrition?.weightKg, dailyCalories: nutrition?.report?.calorieTarget,
            dailyProtein: nutrition?.report?.proteinTarget, isTest: workout.test != nil)
    }

    /// Saves the test results (and body measurement) if any, then marks the session done.
    /// A repeat run of a finished session only adds the new results.
    private func save(_ result: TestResultInput?) -> Bool {
        let now = Date.now
        let kind: MeasurementKind = workout.test == .final ? .final : .weekly
        do {
            if let result {
                let measurements = MeasurementRepository(context: context)
                try measurements.addFitnessTest(
                    kind: kind, date: now, pushUps: result.pushUps,
                    squatsIn60s: result.squatsIn60s, plankSeconds: result.plankSeconds,
                    tableRows: result.tableRows)
                if let body = result.body, let profile {
                    try measurements.addMeasurement(
                        kind: kind, date: now, weightKg: body.weightKg, waistCm: body.waistCm,
                        neckCm: body.neckCm, profile: profile)
                }
            }
            if workout.status != .completed {
                try EnrollmentRepository(context: context).markCompleted(workout, at: now)
            }
            return true
        } catch {
            return false
        }
    }

    @ViewBuilder private func sections(_ outline: WorkoutOutline) -> some View {
        WorkoutCard(
            title: title, dateText: FitFormat.day(workout.date, calendar: calendar),
            minutes: preferences.sessionMinutes, exerciseCount: outline.exerciseCount,
            status: status)

        if let percent = outline.loadPercent {
            FitCard {
                Label {
                    Text("Tuần giảm tải: tạ khoảng \(FitFormat.integer(percent))% tuần trước.")
                        .font(FitFont.cardTitle)
                } icon: {
                    Image(systemName: FitIcon.deload).foregroundStyle(FitColor.warning)
                }
                Text(program.deload.note)
                    .font(FitFont.body)
                    .foregroundStyle(FitColor.textSecondary)
            }
        }

        SectionHeader("Khởi động · \(FitFormat.minutes(outline.warmup.minutes))")
        routine(outline.warmup)

        switch outline.main {
        case .strength(let exercises, let finisher):
            SectionHeader("Bài chính")
            FitCard {
                ForEach(Array(exercises.enumerated()), id: \.offset) { index, planned in
                    if index > 0 { Divider() }
                    exerciseLink(
                        planned.exerciseID, detail: target(planned),
                        accessory: planned.accessory)
                }
            }
            if let finisher { finisherCard(finisher) }
        case .cardio(let cardio, let minutes):
            SectionHeader("Cardio · \(FitFormat.minutes(minutes))")
            cardioCard(cardio)
        case .test(let test):
            SectionHeader("Bài kiểm tra")
            FitCard {
                ForEach(Array(test.items.enumerated()), id: \.offset) { index, item in
                    if index > 0 { Divider() }
                    exerciseLink(item.exercise, detail: item.note)
                }
                Text(
                    "Nghỉ \(FitFormat.minutes(test.restSecondsBetween / 60)) giữa các bài. Đo cân nặng, vòng eo, vòng cổ sau buổi."
                )
                .font(FitFont.caption)
                .foregroundStyle(FitColor.textSecondary)
            }
        }

        SectionHeader("Thả lỏng · \(FitFormat.minutes(outline.cooldown.minutes))")
        routine(outline.cooldown)
    }

    private var status: FitChip.Kind? {
        switch workout.progress(today: .now, calendar: calendar) {
        case .completed: return .completed
        case .missed: return .missed
        case .planned:
            if workout.test != nil { return .fitnessTest }
            return workout.deload ? .deload : nil
        }
    }

    // MARK: Parts

    private func routine(_ routine: ProgramDefinition.Routine) -> some View {
        FitCard {
            ForEach(Array(routine.items.enumerated()), id: \.offset) { index, item in
                if index > 0 { Divider() }
                let detail = [FitFormat.seconds(item.seconds), item.note]
                    .compactMap { $0 }.joined(separator: " · ")
                if let id = item.exercise {
                    exerciseLink(id, detail: detail)
                } else {
                    ExerciseRow(
                        name: item.name ?? "", detail: detail, systemImage: FitIcon.stretch)
                }
            }
        }
    }

    private func finisherCard(_ finisher: ProgramDefinition.Finisher) -> some View {
        FitCard {
            Text("Bài kết thúc · \(finisher.name)").font(FitFont.cardTitle)
            Text(
                "\(FitFormat.range(finisher.rounds.closed)) vòng, mỗi động tác \(FitFormat.seconds(finisher.workSeconds)), nghỉ \(FitFormat.seconds(finisher.restSecondsAfterRound)) sau mỗi vòng."
            )
            .font(FitFont.caption)
            .foregroundStyle(FitColor.textSecondary)
            ForEach(finisher.exercises, id: \.self) { id in
                Divider()
                exerciseLink(id, detail: FitFormat.seconds(finisher.workSeconds))
            }
            Text(finisher.note).font(FitFont.caption).foregroundStyle(FitColor.textSecondary)
        }
    }

    private func cardioCard(_ cardio: ProgramDefinition.Cardio) -> some View {
        FitCard {
            Label {
                Text(
                    "Nhịp tim \(FitFormat.range(cardio.heartRatePercentMax.closed))% tối đa"
                )
            } icon: {
                Image(systemName: FitIcon.energy).foregroundStyle(FitColor.accent)
            }
            .font(FitFont.cardTitle)
            Text(cardio.talkTest).font(FitFont.body).foregroundStyle(FitColor.textSecondary)
            ForEach(Array(cardio.options.enumerated()), id: \.offset) { index, option in
                Divider()
                Text(index == 0 ? option.name : "Hoặc: \(option.name)").font(FitFont.cardTitle)
                if let note = option.note {
                    Text(note).font(FitFont.caption).foregroundStyle(FitColor.textSecondary)
                }
                ForEach(option.exercises, id: \.self) { id in
                    exerciseLink(
                        id, detail: option.workSeconds.map(FitFormat.seconds) ?? "")
                }
            }
        }
    }

    /// Row that pushes the exercise detail.
    private func exerciseLink(_ id: String, detail: String, accessory: Bool = false) -> some View {
        let exercise = content.exercises.exercise(id: id)
        return NavigationLink {
            exerciseDestination(id)
        } label: {
            ExerciseRow(
                name: exercise?.name ?? id,
                detail: accessory ? "\(detail) · phụ" : detail,
                videoThumbnailURL: exercise?.video.youTubeVideo?.thumbnailURL)
        }
        .buttonStyle(.plain)
    }

    /// "3 hiệp × 12 mỗi bên · nghỉ 60 giây": the same single targets the player uses.
    private func target(_ planned: PlannedExercise) -> String {
        let exercise = content.exercises.exercise(id: planned.exerciseID)
        let phase = program.phase(id: workout.phaseID)
        var text =
            exercise?.measure == .time
            ? FitFormat.setsSeconds(
                sets: planned.sets,
                seconds: WorkoutSequence.target(
                    in: planned.holdSeconds, week: workout.week, phase: phase,
                    step: WorkoutSequence.holdStepSeconds))
            : FitFormat.setsReps(
                sets: planned.sets,
                reps: WorkoutSequence.target(in: planned.reps, week: workout.week, phase: phase))
        if exercise?.perSide == true { text = FitFormat.perSide(text) }
        return "\(text) · nghỉ \(FitFormat.seconds(planned.restSeconds.closed.lowerBound))"
    }
}

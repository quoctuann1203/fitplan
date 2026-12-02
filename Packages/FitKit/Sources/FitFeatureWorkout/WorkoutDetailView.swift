// Mẫu: C (Chi tiết) — nội dung chi tiết buổi tập: FitScreen, title inline, các nhóm bằng SectionHeader.
import FitContent
import FitCore
import FitData
import FitDesign
import SwiftUI

struct WorkoutDetailView: View {
    let workout: ScheduledWorkout
    let program: ProgramDefinition
    let content: ContentBundle
    let preferences: TrainingPreferences
    let exerciseDestination: (String) -> AnyView

    @State private var retryCount = 0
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
        #endif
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

    /// "3 hiệp × 8–12 mỗi bên · nghỉ 60–90 giây"
    private func target(_ planned: PlannedExercise) -> String {
        let exercise = content.exercises.exercise(id: planned.exerciseID)
        var text =
            exercise?.measure == .time
            ? FitFormat.setsSeconds(sets: planned.sets, seconds: planned.holdSeconds.closed)
            : FitFormat.setsReps(sets: planned.sets, reps: planned.reps.closed)
        if exercise?.perSide == true { text = FitFormat.perSide(text) }
        let rest = FitFormat.range(planned.restSeconds.closed)
        return "\(text) · nghỉ \(rest)\(FitFormat.unitSpace)giây"
    }
}

// Mẫu: E (Toàn màn hình tập trung) — Workout Player, mở bằng fullScreenCover từ chi tiết buổi.
// Trên: xmark (trái), tạm dừng (phải), thanh tiến độ "Động tác x/y". Giữa: động tác (video, tên,
// hiệp, mục tiêu: đếm ngược / ×12 / bấm giờ) hoặc màn nghỉ (đếm ngược + bài tiếp theo).
// Dưới: một nút chính (Xong / Tiếp theo / Bắt đầu ngay). Xong buổi → màn hoàn thành trong cùng cover.
// Video tự phát, tắt tiếng, lặp. Giọng đọc "3, 2, 1" (tắt/bật bằng nút loa, nhớ trên máy).
import FitContent
import FitCore
import FitDesign
import SwiftUI

#if canImport(UIKit)
    import UIKit
#endif

/// Steps, labels and the finish handler for one run of the player.
struct PlayerSession {
    let title: String
    let steps: [PlayerStep]
    let nutrition: PostWorkoutNutrition.SessionKind
    let weightKg: Double?
    let dailyCalories: ClosedRange<Double>?
    let dailyProtein: ClosedRange<Double>?
    /// A fitness-test session: the completion screen asks for the results.
    let isTest: Bool
}

struct WorkoutPlayerView: View {
    let session: PlayerSession
    let content: ContentBundle
    /// Saves the session as done, with the test results if any; called from the completion
    /// screen's "Xong" (saving while the player is up would rebuild the screens under it).
    /// Returns false if saving failed.
    let onFinish: @MainActor (TestResultInput?) -> Bool

    @State private var state: PlayerState
    @State private var confirmsExit = false
    @State private var saveFailed = false
    @State private var testResult: TestResultInput?
    @State private var voice = PlayerVoice()
    /// Last "3-2-1" number spoken, per step, so each is said once.
    @State private var lastCount: (index: Int, second: Int)?
    /// Per-device preference; not shared or synced.
    @AppStorage("fitplan.player.voiceOn") private var voiceOn = true
    @Environment(\.dismiss) private var dismiss
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.dynamicTypeSize) private var typeSize

    /// Rest added by "+20 giây".
    static let extraRestSeconds = 20

    init(
        session: PlayerSession, content: ContentBundle,
        onFinish: @escaping @MainActor (TestResultInput?) -> Bool
    ) {
        self.session = session
        self.content = content
        self.onFinish = onFinish
        _state = State(initialValue: PlayerState(steps: session.steps, now: .now))
    }

    var body: some View {
        NavigationStack {
            Group {
                if state.isFinished {
                    WorkoutCompleteView(
                        session: session, activeSeconds: state.activeSeconds(at: .now),
                        exerciseCount: state.exercisesDone,
                        measuredPlankSeconds: state.holdSeconds.values.first,
                        saveFailed: saveFailed, testResult: $testResult
                    ) {
                        if onFinish(testResult) { dismiss() } else { saveFailed = true }
                    }
                } else if let step = state.current {
                    playing(step)
                }
            }
            .background(FitColor.background)
        }
        .task {
            while !Task.isCancelled {
                tick()
                try? await Task.sleep(for: .milliseconds(250))
            }
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { tick() }
        }
        .sensoryFeedback(trigger: state.index) { old, _ in feedback(leaving: old) }
        .onChange(of: state.index) { _, _ in announceStep() }
        .onAppear { keepScreenOn(true) }
        .onDisappear {
            keepScreenOn(false)
            voice.deactivate()
        }
    }

    // MARK: Playing

    private func playing(_ step: PlayerStep) -> some View {
        // Fits one screen at normal sizes (the ring shrinks); scrolls at accessibility sizes.
        Group {
            if typeSize.isAccessibilitySize {
                ScrollView { stepStack(step) }
            } else {
                stepStack(step)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
            }
        }
        .id(state.index)
        .transition(.opacity)
        .animation(.easeInOut(duration: 0.2), value: state.index)
        .navigationTitle(navigationTitle(step))
        #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
        #endif
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button("Đóng", systemImage: FitIcon.close) { confirmsExit = true }
            }
            ToolbarItem(placement: .primaryAction) {
                Button(
                    voiceOn ? "Tắt giọng đọc" : "Bật giọng đọc",
                    systemImage: voiceOn ? FitIcon.soundOn : FitIcon.soundOff
                ) { voiceOn.toggle() }
            }
            ToolbarItem(placement: .primaryAction) {
                Button(
                    state.isPaused ? "Tiếp tục" : "Tạm dừng",
                    systemImage: state.isPaused ? FitIcon.play : FitIcon.pause
                ) {
                    if state.isPaused { state.resume(now: .now) } else { state.pause(now: .now) }
                }
            }
        }
        .safeAreaInset(edge: .top, spacing: 0) { progressBar }
        .bottomActionBar(primary: primaryAction(step))
        .confirmationDialog(
            "Dừng buổi tập?", isPresented: $confirmsExit, titleVisibility: .visible
        ) {
            Button("Dừng và thoát", role: .destructive) { dismiss() }
            Button("Tập tiếp", role: .cancel) {}
        } message: {
            Text("Buổi tập chưa xong sẽ không được đánh dấu hoàn thành.")
        }
    }

    private func stepStack(_ step: PlayerStep) -> some View {
        VStack(spacing: FitSpacing.l) {
            switch step {
            case .work(let work): WorkStepView(work: work, state: state, content: content)
            case .rest(let rest): RestStepView(rest: rest, state: state, content: content)
            }
            controls(step)
        }
        .padding(.horizontal, FitSpacing.l)
        .padding(.top, FitSpacing.s)
    }

    private var progressBar: some View {
        VStack(alignment: .leading, spacing: FitSpacing.xs) {
            ProgressView(
                value: Double(max(0, state.workPosition - 1)),
                total: Double(max(1, state.workCount))
            )
            .tint(FitColor.accent)
            Text("Động tác \(FitFormat.fraction(state.workPosition, of: state.workCount))")
                .font(FitFont.caption)
                .foregroundStyle(FitColor.textSecondary)
                .contentTransition(.numericText())
        }
        .dynamicTypeSize(...DynamicTypeSize.accessibility1)
        .padding(.horizontal, FitSpacing.l)
        .padding(.vertical, FitSpacing.s)
        .background(FitColor.background)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(
            "Động tác \(state.workPosition) trên \(state.workCount)")
    }

    /// Previous exercise (on a work step) or "+20 giây" (on a rest).
    @ViewBuilder private func controls(_ step: PlayerStep) -> some View {
        switch step {
        case .work:
            Button("Bài trước", systemImage: FitIcon.previous) { state.previous(now: .now) }
                .font(FitFont.body)
                .frame(minHeight: FitSize.minTapTarget)
                .disabled(!state.steps[..<state.index].contains { $0.work != nil })
        case .rest:
            Button(
                "Thêm \(FitFormat.seconds(Self.extraRestSeconds))", systemImage: FitIcon.addTime
            ) { state.extend(by: TimeInterval(Self.extraRestSeconds)) }
            .font(FitFont.body)
            .frame(minHeight: FitSize.minTapTarget)
        }
    }

    private func primaryAction(_ step: PlayerStep) -> FitAction {
        let next = { state.next(now: .now) }
        switch step {
        case .rest(let rest):
            return FitAction(
                rest.getReady ? "Bắt đầu ngay" : "Bỏ qua nghỉ", systemImage: FitIcon.skip,
                handler: next)
        case .work(let work):
            if work.seconds != nil {
                return FitAction("Tiếp theo", systemImage: FitIcon.skip, handler: next)
            }
            return FitAction("Xong", systemImage: FitIcon.done, handler: next)
        }
    }

    private func navigationTitle(_ step: PlayerStep) -> String {
        switch step {
        case .rest(let rest): rest.getReady ? "Chuẩn bị" : "Nghỉ"
        case .work(let work): work.section.title
        }
    }

    // MARK: Clock, haptics, screen

    private func tick() {
        let now = Date.now
        state.tick(now: now)
        guard voiceOn, let second = state.countdownSecond(at: now) else { return }
        if lastCount?.index != state.index || lastCount?.second != second {
            lastCount = (state.index, second)
            voice.count(second)
        }
    }

    /// "Bắt đầu" when an exercise begins, "Nghỉ" for a rest, "Hoàn thành" at the end.
    private func announceStep() {
        guard voiceOn else { return }
        if state.isFinished {
            voice.say("Hoàn thành")
        } else if case .rest(let rest) = state.current, !rest.getReady {
            voice.say("Nghỉ")
        } else if state.current?.work != nil {
            voice.say("Bắt đầu")
        }
    }

    /// Light tap after an exercise, warning when a rest ends, success at the end.
    private func feedback(leaving old: Int) -> SensoryFeedback? {
        if state.isFinished { return .success }
        guard state.steps.indices.contains(old) else { return nil }
        return state.steps[old].work == nil ? .warning : .impact(weight: .light)
    }

    private func keepScreenOn(_ on: Bool) {
        #if canImport(UIKit)
            UIApplication.shared.isIdleTimerDisabled = on
        #endif
    }
}

// MARK: - Work step

private struct WorkStepView: View {
    let work: WorkStep
    let state: PlayerState
    let content: ContentBundle

    private var exercise: Exercise? { work.exerciseID.flatMap(content.exercises.exercise(id:)) }
    private var name: String { exercise?.name ?? work.name ?? work.exerciseID ?? "" }

    var body: some View {
        VStack(spacing: FitSpacing.m) {
            if let exercise {
                ExerciseVideoPlayer(
                    video: exercise.playerVideo, title: exercise.name, autoplays: true)
            } else {
                // Named warm-up move or a walk: no demo in the library.
                FitColor.fill
                    .aspectRatio(16 / 9, contentMode: .fit)
                    .overlay {
                        Image(systemName: work.section == .cardio ? FitIcon.walk : FitIcon.stretch)
                            .font(FitFont.heroIcon)
                            .foregroundStyle(FitColor.accent)
                    }
                    .clipShape(RoundedRectangle(cornerRadius: FitRadius.card, style: .continuous))
                    .accessibilityHidden(true)
            }

            VStack(spacing: FitSpacing.xs) {
                Text(name)
                    .font(FitFont.sectionTitle)
                    .foregroundStyle(FitColor.textPrimary)
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
                    .minimumScaleFactor(0.7)
                Text(work.detailLine)
                    .font(FitFont.caption)
                    .foregroundStyle(FitColor.textSecondary)
                    .multilineTextAlignment(.center)
            }
            .accessibilityElement(children: .combine)

            target
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }

    @ViewBuilder private var target: some View {
        switch work.target {
        case .seconds(let seconds):
            CircularTimer(
                endsAt: state.endsAt ?? .now, duration: TimeInterval(seconds),
                caption: state.isPaused ? "Đã tạm dừng" : "Còn lại", finishedCaption: "Xong",
                systemImage: state.isPaused ? FitIcon.pause : FitIcon.duration,
                accessibilityLabel: "Thời gian còn lại của \(name)",
                pausedRemaining: state.remaining(at: .now).flatMap { state.isPaused ? $0 : nil })
        case .reps(let reps):
            bigTarget(FitFormat.reps(reps), caption: work.repsPerSide ? "mỗi bên" : "lần")
        case .maxReps:
            bigTarget("Tối đa", caption: "làm đến khi không giữ được kỹ thuật")
        case .maxHold:
            TimelineView(.periodic(from: .now, by: 0.5)) { context in
                bigTarget(
                    FitFormat.timer(state.elapsedInStep(at: context.date)),
                    caption: state.isPaused ? "Đã tạm dừng" : "Giữ lâu nhất có thể")
            }
        }
    }

    private func bigTarget(_ value: String, caption: String) -> some View {
        VStack(spacing: FitSpacing.xs) {
            Text(value)
                .font(FitFont.metricHero)
                .foregroundStyle(FitColor.textPrimary)
                .lineLimit(1)
                .minimumScaleFactor(0.5)
            Text(caption)
                .font(FitFont.caption)
                .foregroundStyle(FitColor.textSecondary)
                .multilineTextAlignment(.center)
        }
        .accessibilityElement(children: .combine)
    }
}

// MARK: - Rest step

private struct RestStepView: View {
    let rest: RestStep
    let state: PlayerState
    let content: ContentBundle

    var body: some View {
        VStack(spacing: FitSpacing.l) {
            CircularTimer(
                endsAt: state.endsAt ?? .now, duration: TimeInterval(rest.seconds),
                caption: state.isPaused ? "Đã tạm dừng" : (rest.getReady ? "Chuẩn bị" : "Nghỉ"),
                finishedCaption: "Bắt đầu",
                systemImage: state.isPaused ? FitIcon.pause : FitIcon.duration,
                accessibilityLabel: rest.getReady ? "Đếm ngược chuẩn bị" : "Thời gian nghỉ",
                pausedRemaining: state.isPaused ? state.remaining(at: .now) : nil
            )
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            if let next = state.nextWork {
                VStack(alignment: .leading, spacing: FitSpacing.s) {
                    Text(
                        "Tiếp theo · \(FitFormat.fraction(state.workPosition, of: state.workCount))"
                    )
                    .font(FitFont.caption)
                    .foregroundStyle(FitColor.textSecondary)
                    FitCard {
                        let exercise = next.exerciseID.flatMap(content.exercises.exercise(id:))
                        if let exercise {
                            ExerciseRow(
                                name: exercise.name, detail: next.previewLine,
                                videoThumbnailURL: exercise.video.youTubeVideo?.thumbnailURL,
                                showsChevron: false)
                        } else {
                            ExerciseRow(
                                name: next.name ?? "", detail: next.previewLine,
                                systemImage: FitIcon.stretch)
                        }
                    }
                }
                .accessibilityElement(children: .combine)
            }
        }
    }
}

// MARK: - Labels

extension WorkStep.Section {
    var title: String {
        switch self {
        case .warmup: "Khởi động"
        case .main: "Bài chính"
        case .finisher: "Bài kết thúc"
        case .cardio: "Cardio"
        case .test: "Kiểm tra thể lực"
        case .cooldown: "Thả lỏng"
        }
    }
}

extension WorkStep {
    /// "×12 mỗi bên", "30 giây", "Tối đa".
    var targetLine: String {
        switch target {
        case .seconds(let s): FitFormat.seconds(s)
        case .reps(let n): repsPerSide ? FitFormat.perSide(FitFormat.reps(n)) : FitFormat.reps(n)
        case .maxReps: "Tối đa"
        case .maxHold: "Giữ lâu nhất"
        }
    }

    /// Row under "Tiếp theo": "×12 · Hiệp 1/3", "25 giây · Bên trái".
    var previewLine: String {
        var parts = [targetLine]
        if section == .main { parts.append(FitFormat.set(set, of: setCount)) }
        if let side { parts.append(side == .left ? "Bên trái" : "Bên phải") }
        return parts.joined(separator: " · ")
    }

    /// "Hiệp 2/3 · Bên trái", "Vòng 1/4", "Khởi động".
    var detailLine: String {
        var parts: [String] = []
        switch section {
        case .main: parts.append(FitFormat.set(set, of: setCount))
        case .finisher, .cardio:
            parts.append(setCount > 1 ? FitFormat.round(set, of: setCount) : section.title)
        default: parts.append(section.title)
        }
        if let side { parts.append(side == .left ? "Bên trái" : "Bên phải") }
        if let note, section != .main { parts.append(note) }
        return parts.joined(separator: " · ")
    }
}

extension Exercise {
    /// The demo as the player component wants it.
    var playerVideo: FitVideo? {
        guard let video = video.youTubeVideo else { return nil }
        let origin = "https://\((Bundle.main.bundleIdentifier ?? "fitplan.app").lowercased())"
        return FitVideo(
            embedURL: video.embedURL(origin: origin, loopsMuted: true),
            thumbnailURL: video.thumbnailURL,
            watchURL: video.watchURL, credit: self.video.credit)
    }
}

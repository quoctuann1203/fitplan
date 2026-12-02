// Mẫu: E (Toàn màn hình tập trung) — Onboarding, trình bày bằng fullScreenCover.
// Khác mẫu E: không có nút đóng (xmark) vì phải có hồ sơ mới dùng được app; bước 1–4 có "Quay lại".
// Luồng: màn chào → 4 bước. Đổi bước trượt ngang theo hướng đi (Reduce Motion: chỉ mờ dần).
import FitData
import FitDesign
import SwiftData
import SwiftUI

/// Root view of the Onboarding feature — the only public symbol of this module.
/// Present it full screen while there is no `UserProfile`; it saves the profile and the
/// baseline measurement, then calls `onFinish`.
public struct OnboardingRootView: View {
    private let onFinish: () -> Void
    @State private var model: OnboardingModel
    @State private var showsWelcome: Bool
    @State private var movesForward = true
    @State private var saveError: String?
    @Environment(\.modelContext) private var context
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    public init(onFinish: @escaping () -> Void = {}) {
        self.onFinish = onFinish
        var model = OnboardingModel()
        var showsWelcome = true
        #if DEBUG
            if let step = OnboardingDebugLaunch.step.flatMap(OnboardingModel.Step.init(rawValue:)) {
                model = .preview(step: step)
                showsWelcome = false
            }
        #endif
        _model = State(initialValue: model)
        _showsWelcome = State(initialValue: showsWelcome)
    }

    init(model: OnboardingModel, showsWelcome: Bool = false) {
        self.onFinish = {}
        _model = State(initialValue: model)
        _showsWelcome = State(initialValue: showsWelcome)
    }

    public var body: some View {
        NavigationStack {
            ZStack {
                if showsWelcome {
                    WelcomeStepView()
                        .bottomActionBar(
                            primary: FitAction("Bắt đầu") {
                                go(forward: true) { showsWelcome = false }
                            }
                        )
                        #if os(iOS)
                            .toolbar(.hidden, for: .navigationBar)
                        #endif
                        .transition(stepTransition)
                } else {
                    steps
                        .transition(stepTransition)
                }
            }
            .background(FitColor.background)
        }
        .alert(
            "Không lưu được hồ sơ",
            isPresented: Binding(get: { saveError != nil }, set: { if !$0 { saveError = nil } })
        ) {
            Button("Đóng", role: .cancel) {}
        } message: {
            Text(saveError ?? "")
        }
    }

    private var steps: some View {
        ZStack {
            stepContent
                .id(model.step)
                .transition(stepTransition)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .navigationTitle(model.step.title)
        #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
        #endif
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button("Quay lại", systemImage: FitIcon.back) {
                    go(forward: false) {
                        if model.step == .profile { showsWelcome = true } else { model.back() }
                    }
                }
            }
        }
        .safeAreaInset(edge: .top, spacing: 0) {
            StepProgressBar(
                current: model.step.rawValue, total: OnboardingModel.Step.allCases.count
            )
            .padding(.horizontal, FitSpacing.l)
            .padding(.vertical, FitSpacing.s)
            .frame(maxWidth: .infinity)
            .background(FitColor.background)
        }
        .bottomActionBar(primary: primaryAction)
        .background(FitColor.background)
    }

    /// Slides in from the side we are heading to; fades only with Reduce Motion.
    private var stepTransition: AnyTransition {
        if reduceMotion { return .opacity }
        return .asymmetric(
            insertion: .move(edge: movesForward ? .trailing : .leading).combined(with: .opacity),
            removal: .move(edge: movesForward ? .leading : .trailing).combined(with: .opacity))
    }

    /// Sets the direction first, then changes the step in the next update, so the outgoing
    /// screen leaves with the new direction too.
    private func go(forward: Bool, _ change: @escaping @MainActor () -> Void) {
        movesForward = forward
        Task { @MainActor in
            withAnimation(reduceMotion ? .easeInOut(duration: 0.2) : .snappy(duration: 0.35)) {
                change()
            }
        }
    }

    @ViewBuilder private var stepContent: some View {
        switch model.step {
        case .profile: ProfileStepView(model: model)
        case .parq: ParqStepView(model: model)
        case .measurements: MeasurementStepView(model: model)
        case .summary:
            if let report = model.report, let waist = model.waistCm {
                BaselineSummaryView(report: report, waistCm: waist)
            } else {
                FitErrorState(message: "Thiếu số đo để tính chỉ số.") {
                    go(forward: false) { model.back() }
                }
            }
        }
    }

    private var primaryAction: FitAction {
        switch model.step {
        case .summary:
            FitAction("Bắt đầu chương trình", isEnabled: model.canContinue) { finish() }
        default:
            FitAction("Tiếp tục", isEnabled: model.canContinue) {
                go(forward: true) { model.next() }
            }
        }
    }

    private func finish() {
        do {
            try model.finish(context: context)
            onFinish()
        } catch {
            saveError = "Kiểm tra lại thông tin rồi thử lại. (\(error))"
        }
    }
}

#if DEBUG
    /// DEBUG launch hook: `-onboardingPreviewStep <1-4>` opens onboarding at that step with the
    /// reference user's values filled in, so each step can be checked without tapping through.
    public enum OnboardingDebugLaunch {
        public static var step: Int? {
            let value = UserDefaults.standard.integer(forKey: "onboardingPreviewStep")
            return value == 0 ? nil : value
        }
    }
#endif

private struct OnboardingSample: View {
    let step: OnboardingModel.Step
    var showsWelcome = false

    var body: some View {
        OnboardingRootView(model: .preview(step: step), showsWelcome: showsWelcome)
            .modelContainer(try! makeContainer(inMemory: true))  // Preview only.
    }
}

#Preview("Light · Màn chào") { OnboardingSample(step: .profile, showsWelcome: true) }
#Preview("Light · Hồ sơ") { OnboardingSample(step: .profile) }
#Preview("Dark · Hồ sơ xuất phát") { OnboardingSample(step: .summary).preferredColorScheme(.dark) }
#Preview("A11y 3 · Số đo") {
    OnboardingSample(step: .measurements).dynamicTypeSize(.accessibility3)
}

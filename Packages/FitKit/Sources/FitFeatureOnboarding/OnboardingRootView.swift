// Mẫu: E (Toàn màn hình tập trung) — Onboarding, trình bày bằng fullScreenCover.
// Khác mẫu E: không có nút đóng (xmark) vì phải có hồ sơ mới dùng được app; bước 2–4 có "Quay lại".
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
    @State private var saveError: String?
    @Environment(\.modelContext) private var context

    public init(onFinish: @escaping () -> Void = {}) {
        self.onFinish = onFinish
        var model = OnboardingModel()
        #if DEBUG
            if let step = OnboardingDebugLaunch.step.flatMap(OnboardingModel.Step.init(rawValue:)) {
                model = .preview(step: step)
            }
        #endif
        _model = State(initialValue: model)
    }

    init(model: OnboardingModel) {
        self.onFinish = {}
        _model = State(initialValue: model)
    }

    public var body: some View {
        NavigationStack {
            stepContent
                .navigationTitle(model.step.title)
                #if os(iOS)
                    .navigationBarTitleDisplayMode(.inline)
                #endif
                .toolbar {
                    if model.step != .profile {
                        ToolbarItem(placement: .cancellationAction) {
                            Button("Quay lại", systemImage: FitIcon.back) { model.back() }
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
        .alert(
            "Không lưu được hồ sơ",
            isPresented: Binding(get: { saveError != nil }, set: { if !$0 { saveError = nil } })
        ) {
            Button("Đóng", role: .cancel) {}
        } message: {
            Text(saveError ?? "")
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
                FitErrorState(message: "Thiếu số đo để tính chỉ số.") { model.back() }
            }
        }
    }

    private var primaryAction: FitAction {
        switch model.step {
        case .summary:
            FitAction("Bắt đầu chương trình", isEnabled: model.canContinue) { finish() }
        default:
            FitAction("Tiếp tục", isEnabled: model.canContinue) { model.next() }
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

    var body: some View {
        OnboardingRootView(model: .preview(step: step))
            .modelContainer(try! makeContainer(inMemory: true))  // Preview only.
    }
}

#Preview("Light · Hồ sơ") { OnboardingSample(step: .profile) }
#Preview("Dark · Hồ sơ xuất phát") { OnboardingSample(step: .summary).preferredColorScheme(.dark) }
#Preview("A11y 3 · Số đo") {
    OnboardingSample(step: .measurements).dynamicTypeSize(.accessibility3)
}

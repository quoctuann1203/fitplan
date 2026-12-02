// Mẫu: A (Tab gốc dạng thẻ) — tab Tiến trình. Chưa làm: tạm hiện FitEmptyState.
import FitDesign
import SwiftUI

/// Root view of the Progress feature — the only public symbol of this module.
public struct ProgressRootView: View {
    public init() {}

    public var body: some View {
        FitEmptyState(
            "Sắp có", systemImage: FitIcon.progress,
            message: "Biểu đồ vòng eo, cân nặng và % mỡ so với số đo đầu vào sẽ hiện ở đây.")
    }
}

#Preview("Light") { ProgressRootView() }
#Preview("Dark") { ProgressRootView().preferredColorScheme(.dark) }
#Preview("A11y 3") { ProgressRootView().dynamicTypeSize(.accessibility3) }

// Mẫu: component — trạng thái rỗng cho mọi màn có dữ liệu (A–C).
import SwiftUI

/// `ContentUnavailableView` with one optional action.
public struct FitEmptyState: View {
    private let title: String
    private let systemImage: String
    private let message: String
    private let actionTitle: String?
    private let action: (() -> Void)?

    public init(
        _ title: String, systemImage: String, message: String, actionTitle: String? = nil,
        action: (() -> Void)? = nil
    ) {
        self.title = title
        self.systemImage = systemImage
        self.message = message
        self.actionTitle = actionTitle
        self.action = action
    }

    public var body: some View {
        ContentUnavailableView {
            Label(title, systemImage: systemImage)
        } description: {
            Text(message)
        } actions: {
            if let actionTitle, let action {
                Button(actionTitle, action: action)
                    .buttonStyle(.borderedProminent)
                    .tint(FitColor.accent)
                    .foregroundStyle(FitColor.onAccent)
                    .font(FitFont.button)
                    .controlSize(.large)
            }
        }
    }
}

private struct FitEmptyStateSample: View {
    var body: some View {
        NavigationStack {
            FitEmptyState(
                "Chưa có số đo", systemImage: FitIcon.waist,
                message: "Đo cân nặng và vòng eo để bắt đầu theo dõi tiến trình.",
                actionTitle: "Đo ngay"
            ) {}
            .background(FitColor.background)
            .navigationTitle("Tiến trình")
        }
    }
}

#Preview("Light") { FitEmptyStateSample() }
#Preview("Dark") { FitEmptyStateSample().preferredColorScheme(.dark) }
#Preview("A11y 3") { FitEmptyStateSample().dynamicTypeSize(.accessibility3) }

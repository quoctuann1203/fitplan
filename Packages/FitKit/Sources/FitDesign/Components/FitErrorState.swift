// Mẫu: component — trạng thái lỗi cho màn có thể lỗi (A–C).
import SwiftUI

/// Error message with a "Thử lại" button.
public struct FitErrorState: View {
    private let title: String
    private let message: String
    private let retry: () -> Void

    public init(
        _ title: String = "Không tải được dữ liệu",
        message: String = "Đã có lỗi xảy ra. Bạn thử lại nhé.",
        retry: @escaping () -> Void
    ) {
        self.title = title
        self.message = message
        self.retry = retry
    }

    public var body: some View {
        ContentUnavailableView {
            Label(title, systemImage: FitIcon.error)
        } description: {
            Text(message)
        } actions: {
            Button("Thử lại", systemImage: "arrow.clockwise", action: retry)
                .buttonStyle(.bordered)
                .tint(FitColor.accent)
                .font(FitFont.button)
                .controlSize(.large)
        }
    }
}

private struct FitErrorStateSample: View {
    var body: some View {
        NavigationStack {
            FitErrorState {}
                .background(FitColor.background)
                .navigationTitle("Tiến trình")
        }
    }
}

#Preview("Light") { FitErrorStateSample() }
#Preview("Dark") { FitErrorStateSample().preferredColorScheme(.dark) }
#Preview("A11y 3") { FitErrorStateSample().dynamicTypeSize(.accessibility3) }

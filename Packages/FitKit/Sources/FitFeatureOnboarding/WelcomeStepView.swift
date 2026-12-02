// Mẫu: E (Toàn màn hình tập trung) — màn chào trước bước 1 Onboarding. Nút chính ở BottomActionBar
// do OnboardingRootView gắn.
import FitDesign
import SwiftUI

/// What the program does and how long setup takes, before asking for any data.
struct WelcomeStepView: View {
    @State private var appeared = false
    @ScaledMetric(relativeTo: .largeTitle) private var heroSize: CGFloat = 88
    @ScaledMetric(relativeTo: .headline) private var iconColumn: CGFloat = 28

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: FitSpacing.xl) {
                Image(systemName: FitIcon.today)
                    .font(FitFont.heroIcon)
                    .foregroundStyle(FitColor.onAccent)
                    .frame(width: heroSize, height: heroSize)
                    .background(
                        FitColor.accent,
                        in: RoundedRectangle(cornerRadius: FitRadius.card, style: .continuous)
                    )
                    .symbolEffect(.bounce, value: appeared)
                    .accessibilityHidden(true)

                VStack(alignment: .leading, spacing: FitSpacing.s) {
                    Text("12 tuần giảm mỡ, tăng cơ tại nhà")
                        .font(FitFont.heroTitle)
                        .foregroundStyle(FitColor.textPrimary)
                        .accessibilityAddTraits(.isHeader)
                    Text(
                        "Chương trình cho người skinny fat: tập 3–5 buổi mỗi tuần, đo eo để thấy mình tiến bộ."
                    )
                    .font(FitFont.body)
                    .foregroundStyle(FitColor.textSecondary)
                }

                VStack(alignment: .leading, spacing: FitSpacing.l) {
                    feature(
                        FitIcon.schedule, "Lịch tập theo ngày bạn chọn",
                        "Mỗi buổi 30–60 phút, nhắc tập đúng giờ.")
                    feature(
                        FitIcon.video, "Video hướng dẫn từng động tác",
                        "Xem cách làm đúng ngay trong buổi tập.")
                    feature(
                        FitIcon.progress, "Theo dõi eo, cân nặng, % mỡ",
                        "So sánh với số đo đầu vào sau mỗi tuần.")
                    feature(
                        FitIcon.privacy, "Số đo chỉ lưu trên máy bạn",
                        "Không cần tài khoản. Video phát từ YouTube.")
                }
            }
            .padding(.horizontal, FitSpacing.l)
            .padding(.vertical, FitSpacing.xl)
            .containerRelativeFrame(.horizontal, alignment: .leading)
        }
        .background(FitColor.background)
        .onAppear { appeared = true }
    }

    private func feature(_ icon: String, _ title: String, _ detail: String) -> some View {
        HStack(alignment: .top, spacing: FitSpacing.m) {
            Image(systemName: icon)
                .font(FitFont.cardTitle)
                .foregroundStyle(FitColor.accent)
                .frame(width: iconColumn)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: FitSpacing.xs) {
                Text(title).font(FitFont.cardTitle).foregroundStyle(FitColor.textPrimary)
                Text(detail).font(FitFont.caption).foregroundStyle(FitColor.textSecondary)
            }
        }
        .accessibilityElement(children: .combine)
    }
}

#Preview("Light") { WelcomeStepView() }
#Preview("Dark") { WelcomeStepView().preferredColorScheme(.dark) }
#Preview("A11y 3") { WelcomeStepView().dynamicTypeSize(.accessibility3) }

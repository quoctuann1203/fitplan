// Mẫu: component — danh sách bước đánh số trong thẻ, cho mẫu C (chi tiết động tác).
import SwiftUI

/// Numbered steps: an accent number badge and the text, wrapping freely.
public struct FitStepList: View {
    private let steps: [String]
    @ScaledMetric(relativeTo: .body) private var badge: CGFloat = 28

    public init(_ steps: [String]) {
        self.steps = steps
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: FitSpacing.m) {
            ForEach(Array(steps.enumerated()), id: \.offset) { index, step in
                HStack(alignment: .top, spacing: FitSpacing.m) {
                    Text(FitFormat.integer(index + 1))
                        .font(FitFont.caption.weight(.semibold).monospacedDigit())
                        .foregroundStyle(FitColor.onAccent)
                        .frame(width: badge, height: badge)
                        .background(FitColor.accent, in: Circle())
                        .accessibilityHidden(true)
                    Text(step)
                        .font(FitFont.body)
                        .foregroundStyle(FitColor.textPrimary)
                        .fixedSize(horizontal: false, vertical: true)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .accessibilityElement(children: .combine)
                .accessibilityLabel("Bước \(index + 1): \(step)")
            }
        }
    }
}

private struct FitStepListSample: View {
    var body: some View {
        FitScreen {
            FitCard {
                FitStepList([
                    "Đứng hai chân rộng bằng vai, mũi chân hơi mở ra ngoài.",
                    "Đẩy hông ra sau và gập gối, hạ người đến khi đùi gần song song sàn.",
                    "Giữ ngực mở, gót chân bám sàn.",
                    "Đạp cả bàn chân xuống sàn để đứng lên.",
                ])
            }
        }
    }
}

#Preview("Light") { FitStepListSample() }
#Preview("Dark") { FitStepListSample().preferredColorScheme(.dark) }
#Preview("A11y 3") { FitStepListSample().dynamicTypeSize(.accessibility3) }

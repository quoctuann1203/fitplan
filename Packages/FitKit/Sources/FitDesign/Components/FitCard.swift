// Mẫu: component — thẻ dùng trong mẫu A và C.
import SwiftUI

/// Card on `surface`, corner radius `card`, padding `l`. Fills the available width.
public struct FitCard<Content: View>: View {
    private let content: Content

    public init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: FitSpacing.s) {
            content
        }
        .padding(FitSpacing.l)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            FitColor.surface,
            in: RoundedRectangle(cornerRadius: FitRadius.card, style: .continuous))
    }
}

private struct FitCardSample: View {
    var body: some View {
        FitScreen {
            FitCard {
                Text("Mục tiêu hôm nay").font(FitFont.cardTitle)
                Text("Tập toàn thân 45 phút, giữ nhịp đều.")
                    .font(FitFont.body)
                    .foregroundStyle(FitColor.textPrimary)
            }
        }
    }
}

#Preview("Light") { FitCardSample() }
#Preview("Dark") { FitCardSample().preferredColorScheme(.dark) }
#Preview("A11y 3") { FitCardSample().dynamicTypeSize(.accessibility3) }

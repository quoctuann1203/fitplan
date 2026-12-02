// Mẫu: component khung màn — dùng cho mẫu A (Tab gốc dạng thẻ) và C (Chi tiết).
import SwiftUI

/// Card-style screen body: ScrollView on `background`, side margin `l`, `m` between cards.
/// Put `SectionHeader`s between groups; they add the extra space to reach `xl`.
public struct FitScreen<Content: View>: View {
    private let content: Content

    public init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    public var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: FitSpacing.m) {
                content
            }
            .padding(.horizontal, FitSpacing.l)
            .padding(.vertical, FitSpacing.m)
            // Pin the column to the screen width: one over-wide child must not widen
            // (and off-centre) the whole column at large text sizes.
            .containerRelativeFrame(.horizontal, alignment: .leading)
        }
        .background(FitColor.background)
    }
}

private struct FitScreenSample: View {
    var body: some View {
        NavigationStack {
            FitScreen {
                FitCard { Text("Thẻ thứ nhất").font(FitFont.body) }
                FitCard { Text("Thẻ thứ hai").font(FitFont.body) }
                SectionHeader("Nhóm khác")
                FitCard { Text("Thẻ thứ ba").font(FitFont.body) }
            }
            .navigationTitle("Hôm nay")
        }
    }
}

#Preview("Light") { FitScreenSample() }
#Preview("Dark") { FitScreenSample().preferredColorScheme(.dark) }
#Preview("A11y 3") { FitScreenSample().dynamicTypeSize(.accessibility3) }

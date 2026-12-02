// Mẫu: component — tiêu đề nhóm trong mẫu A và C.
import SwiftUI

/// Group title with an optional secondary action ("Xem tất cả").
/// Adds `m` above itself so that, inside `FitScreen`, groups end up `xl` apart.
public struct SectionHeader: View {
    private let title: String
    private let actionTitle: String?
    private let action: (() -> Void)?
    @Environment(\.dynamicTypeSize) private var typeSize

    public init(_ title: String, actionTitle: String? = nil, action: (() -> Void)? = nil) {
        self.title = title
        self.actionTitle = actionTitle
        self.action = action
    }

    public var body: some View {
        let layout =
            typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: FitSpacing.xs))
            : AnyLayout(HStackLayout(alignment: .firstTextBaseline, spacing: FitSpacing.s))
        layout {
            Text(title)
                .font(FitFont.sectionTitle)
                .foregroundStyle(FitColor.textPrimary)
                // A single long word cannot wrap; shrink it rather than clip it.
                .minimumScaleFactor(0.5)
                .frame(maxWidth: .infinity, alignment: .leading)
                .accessibilityAddTraits(.isHeader)
            if let actionTitle, let action {
                Button(actionTitle, action: action)
                    .font(FitFont.body)
                    .tint(FitColor.accent)
                    .frame(minHeight: FitSize.minTapTarget)
            }
        }
        .frame(minHeight: FitSize.minTapTarget)
        .padding(.top, FitSpacing.m)
    }
}

private struct SectionHeaderSample: View {
    var body: some View {
        FitScreen {
            SectionHeader("Tuần này", actionTitle: "Xem tất cả") {}
            FitCard { Text("Nội dung").font(FitFont.body) }
            SectionHeader("Chỉ số")
        }
    }
}

#Preview("Light") { SectionHeaderSample() }
#Preview("Dark") { SectionHeaderSample().preferredColorScheme(.dark) }
#Preview("A11y 3") { SectionHeaderSample().dynamicTypeSize(.accessibility3) }

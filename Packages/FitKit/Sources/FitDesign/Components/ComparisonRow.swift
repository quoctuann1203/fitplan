// Mẫu: component — hàng so sánh trong màn Kết quả (mẫu A).
import SwiftUI

/// Before → After → change, for the end-of-program results.
public struct ComparisonRow: View {
    private let label: String
    private let systemImage: String
    private let before: String
    private let after: String
    private let change: MetricChange?

    /// `before` / `after` are fully formatted ("69,0 kg"); pass "—" when missing.
    /// `change` is nil when it cannot be computed (a reading is missing).
    public init(
        _ label: String, systemImage: String, before: String, after: String, change: MetricChange?
    ) {
        self.label = label
        self.systemImage = systemImage
        self.before = before
        self.after = after
        self.change = change
    }

    public var body: some View {
        // One line when it fits; otherwise label on top and values underneath.
        ViewThatFits(in: .horizontal) {
            HStack(alignment: .firstTextBaseline, spacing: FitSpacing.s) {
                labelView
                Spacer(minLength: FitSpacing.s)
                values
            }
            VStack(alignment: .leading, spacing: FitSpacing.xs) {
                labelView
                ViewThatFits(in: .horizontal) {
                    values
                    // Last resort: allowed to wrap, so it always fits.
                    VStack(alignment: .leading, spacing: FitSpacing.xs) {
                        beforeAfter(wraps: true)
                        changeView
                    }
                }
            }
        }
        .frame(minHeight: FitSize.minTapTarget)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityText)
    }

    private var labelView: some View {
        Label(label, systemImage: systemImage)
            .font(FitFont.body)
            .foregroundStyle(FitColor.textPrimary)
    }

    private var values: some View {
        HStack(alignment: .firstTextBaseline, spacing: FitSpacing.s) {
            beforeAfter(wraps: false)
            changeView
        }
    }

    @ViewBuilder private func beforeAfter(wraps: Bool) -> some View {
        let row = HStack(alignment: .firstTextBaseline, spacing: FitSpacing.xs) {
            Text(before).foregroundStyle(FitColor.textSecondary)
            Image(systemName: "arrow.right")
                .imageScale(.small)
                .foregroundStyle(FitColor.textSecondary)
            Text(after).foregroundStyle(FitColor.textPrimary).fontWeight(.semibold)
        }
        .font(FitFont.body.monospacedDigit())
        if wraps {
            row
        } else {
            row.lineLimit(1).fixedSize()
        }
    }

    @ViewBuilder private var changeView: some View {
        if let change {
            ChangeLabel(change: change).lineLimit(1).fixedSize()
        }
    }

    private var accessibilityText: String {
        var text = "\(label): trước \(before), sau \(after)"
        if let change { text += ", \(change.accessibilityText)" }
        return text
    }
}

private struct ComparisonRowSample: View {
    var body: some View {
        FitScreen {
            FitCard {
                ComparisonRow(
                    "Cân nặng", systemImage: FitIcon.weight, before: FitFormat.weight(69),
                    after: FitFormat.weight(66.5),
                    change: .delta(-2.5, unit: "kg", lowerIsBetter: true))
                Divider()
                ComparisonRow(
                    "Vòng eo", systemImage: FitIcon.waist, before: FitFormat.length(84),
                    after: FitFormat.length(85), change: .delta(1, unit: "cm", lowerIsBetter: true))
                Divider()
                ComparisonRow(
                    "% mỡ", systemImage: FitIcon.bodyFat, before: FitFormat.percent(18.1),
                    after: FitFormat.percent(18.1),
                    change: .delta(0, unit: "%", lowerIsBetter: true))
            }
        }
    }
}

#Preview("Light") { ComparisonRowSample() }
#Preview("Dark") { ComparisonRowSample().preferredColorScheme(.dark) }
#Preview("A11y 3") { ComparisonRowSample().dynamicTypeSize(.accessibility3) }

// Mẫu: component — lưới chỉ số trong mẫu A.
import SwiftUI

/// Two-column grid of `MetricCard`s with equal row heights; one column at accessibility sizes.
public struct MetricGrid: View {
    private let items: [MetricItem]
    @Environment(\.dynamicTypeSize) private var typeSize

    public init(_ items: [MetricItem]) {
        self.items = items
    }

    public var body: some View {
        let columns = typeSize.isAccessibilitySize ? 1 : 2
        Grid(horizontalSpacing: FitSpacing.m, verticalSpacing: FitSpacing.m) {
            ForEach(rows(columns: columns), id: \.first!.id) { row in
                GridRow {
                    ForEach(row) { item in
                        MetricCard(item).frame(maxHeight: .infinity, alignment: .top)
                    }
                    if row.count < columns {
                        Color.clear.gridCellUnsizedAxes([.horizontal, .vertical])
                    }
                }
            }
        }
    }

    private func rows(columns: Int) -> [[MetricItem]] {
        stride(from: 0, to: items.count, by: columns).map {
            Array(items[$0..<min($0 + columns, items.count)])
        }
    }
}

private struct MetricGridSample: View {
    var body: some View {
        FitScreen {
            MetricGrid(MetricItem.samples)
            MetricGrid(Array(MetricItem.samples.prefix(3)))
        }
    }
}

#Preview("Light") { MetricGridSample() }
#Preview("Dark") { MetricGridSample().preferredColorScheme(.dark) }
#Preview("A11y 3") { MetricGridSample().dynamicTypeSize(.accessibility3) }

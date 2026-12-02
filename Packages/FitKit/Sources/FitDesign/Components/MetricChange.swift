// Mẫu: component — mũi tên thay đổi dùng trong MetricCard, ComparisonRow (mẫu A).
import SwiftUI

/// A change between two readings, shown with an arrow and a good/bad color.
/// Color is never the only signal: the arrow and the sign carry the same meaning.
public struct MetricChange: Sendable, Equatable {
    public enum Direction: Sendable { case up, down, flat }
    public enum Sentiment: Sendable { case good, bad, neutral }

    /// Already formatted, e.g. "−0,5 kg" (see `FitFormat.change`).
    public var text: String
    public var direction: Direction
    public var sentiment: Sentiment

    public init(text: String, direction: Direction, sentiment: Sentiment) {
        self.text = text
        self.direction = direction
        self.sentiment = sentiment
    }

    /// Builds a change from a raw delta. `lowerIsBetter` is true for weight, waist and body fat.
    public static func delta(
        _ delta: Double, unit: String, fractionDigits: Int = 1, lowerIsBetter: Bool
    ) -> MetricChange {
        let text = FitFormat.change(delta, fractionDigits: fractionDigits, unit: unit)
        let threshold = 0.5 / pow(10, Double(fractionDigits))
        guard abs(delta) >= threshold else {
            return MetricChange(text: text, direction: .flat, sentiment: .neutral)
        }
        let isDown = delta < 0
        return MetricChange(
            text: text, direction: isDown ? .down : .up,
            sentiment: isDown == lowerIsBetter ? .good : .bad)
    }

    var color: Color {
        switch sentiment {
        case .good: FitColor.positive
        case .bad: FitColor.negative
        case .neutral: FitColor.textSecondary
        }
    }

    var icon: String {
        switch direction {
        case .up: FitIcon.increase
        case .down: FitIcon.decrease
        case .flat: FitIcon.unchanged
        }
    }

    var accessibilityText: String {
        let verb =
            switch direction {
            case .up: "tăng"
            case .down: "giảm"
            case .flat: "không đổi"
            }
        let judgement =
            switch sentiment {
            case .good: ", tốt"
            case .bad: ", xấu đi"
            case .neutral: ""
            }
        return direction == .flat ? verb : "\(verb) \(text)\(judgement)"
    }
}

/// Arrow + signed text in the sentiment color. Internal building block.
struct ChangeLabel: View {
    let change: MetricChange

    var body: some View {
        HStack(spacing: FitSpacing.xs) {
            Image(systemName: change.icon).imageScale(.small)
            Text(change.text).monospacedDigit()
        }
        .font(FitFont.caption.weight(.semibold))
        .foregroundStyle(change.color)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(change.accessibilityText)
    }
}

private struct ChangeLabelSample: View {
    var body: some View {
        FitScreen {
            ChangeLabel(change: .delta(-0.5, unit: "kg", lowerIsBetter: true))
            ChangeLabel(change: .delta(1, unit: "cm", lowerIsBetter: true))
            ChangeLabel(change: .delta(0, unit: "%", lowerIsBetter: true))
        }
    }
}

#Preview("Light") { ChangeLabelSample() }
#Preview("Dark") { ChangeLabelSample().preferredColorScheme(.dark) }
#Preview("A11y 3") { ChangeLabelSample().dynamicTypeSize(.accessibility3) }

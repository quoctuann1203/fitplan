// Mẫu: component — nhãn trạng thái trong WorkoutCard, lịch (mẫu A, B).
import SwiftUI

/// Capsule status label. The text stays `textPrimary` for contrast; the icon carries the color.
public struct FitChip: View {
    public enum Kind: Sendable, CaseIterable {
        case deload, fitnessTest, completed, missed, rest

        var title: String {
            switch self {
            case .deload: "Deload"
            case .fitnessTest: "Test"
            case .completed: "Hoàn thành"
            case .missed: "Bỏ lỡ"
            case .rest: "Nghỉ"
            }
        }

        var icon: String {
            switch self {
            case .deload: FitIcon.deload
            case .fitnessTest: FitIcon.fitnessTest
            case .completed: FitIcon.completed
            case .missed: FitIcon.missed
            case .rest: FitIcon.rest
            }
        }

        var color: Color {
            switch self {
            case .deload: FitColor.warning
            case .fitnessTest: FitColor.accent
            case .completed: FitColor.positive
            case .missed: FitColor.negative
            case .rest: FitColor.textSecondary
            }
        }
    }

    private let kind: Kind

    public init(_ kind: Kind) {
        self.kind = kind
    }

    public var body: some View {
        HStack(spacing: FitSpacing.xs) {
            Image(systemName: kind.icon).foregroundStyle(kind.color)
            Text(kind.title).foregroundStyle(FitColor.textPrimary)
        }
        .font(FitFont.caption.weight(.medium))
        .padding(.horizontal, FitSpacing.s)
        .padding(.vertical, FitSpacing.xs)
        .background(kind.color.opacity(0.15), in: Capsule())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(kind.title)
    }
}

private struct FitChipSample: View {
    var body: some View {
        FitScreen {
            ForEach(FitChip.Kind.allCases, id: \.self) { FitChip($0) }
        }
    }
}

#Preview("Light") { FitChipSample() }
#Preview("Dark") { FitChipSample().preferredColorScheme(.dark) }
#Preview("A11y 3") { FitChipSample().dynamicTypeSize(.accessibility3) }

// Mẫu: component — hàng động tác trong mẫu B (Thư viện) và C (chi tiết buổi).
import SwiftUI

/// Exercise row: thumbnail, name, sets × reps, chevron.
/// Inside a `List` + `NavigationLink`, pass `showsChevron: false` (the system draws one).
public struct ExerciseRow: View {
    private let name: String
    private let detail: String
    private let thumbnail: Image?
    private let showsChevron: Bool
    @ScaledMetric(relativeTo: .body) private var thumbSize: CGFloat = 56
    @Environment(\.dynamicTypeSize) private var typeSize

    /// - Parameter detail: e.g. `FitFormat.setsReps(sets: 3, reps: 12)`.
    public init(name: String, detail: String, thumbnail: Image? = nil, showsChevron: Bool = true) {
        self.name = name
        self.detail = detail
        self.thumbnail = thumbnail
        self.showsChevron = showsChevron
    }

    public var body: some View {
        HStack(spacing: FitSpacing.m) {
            if !typeSize.isAccessibilitySize {
                ExerciseThumbnail(image: thumbnail)
                    .frame(width: thumbSize, height: thumbSize)
            }
            VStack(alignment: .leading, spacing: FitSpacing.xs) {
                Text(name)
                    .font(FitFont.body)
                    .foregroundStyle(FitColor.textPrimary)
                Text(detail)
                    .font(FitFont.caption)
                    .foregroundStyle(FitColor.textSecondary)
            }
            Spacer(minLength: 0)
            if showsChevron {
                Image(systemName: FitIcon.chevron)
                    .font(FitFont.caption.weight(.semibold))
                    .foregroundStyle(FitColor.textSecondary)
                    .accessibilityHidden(true)
            }
        }
        .frame(minHeight: FitSize.minTapTarget)
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }
}

/// Small rounded thumbnail with a placeholder when there is no image yet.
struct ExerciseThumbnail: View {
    let image: Image?

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: FitRadius.control, style: .continuous)
        // The fill takes the proposed size; the image is an overlay so it can never grow the frame.
        FitColor.fill
            .overlay {
                if let image {
                    image.resizable().scaledToFill()
                } else {
                    Image(systemName: FitIcon.exercisePlaceholder)
                        .foregroundStyle(FitColor.textSecondary)
                }
            }
            .clipShape(shape)
            .accessibilityHidden(true)
    }
}

private struct ExerciseRowSample: View {
    var body: some View {
        NavigationStack {
            List {
                Section("Có ảnh") {
                    ExerciseRow(
                        name: "Squat", detail: FitFormat.setsReps(sets: 3, reps: 12),
                        thumbnail: Image(systemName: "figure.strengthtraining.functional"))
                    ExerciseRow(
                        name: "Plank", detail: FitFormat.setsSeconds(sets: 3, seconds: 30),
                        thumbnail: Image(systemName: "figure.core.training"))
                }
                Section("Chưa có ảnh") {
                    ExerciseRow(
                        name: "Hít đất nghiêng", detail: FitFormat.setsReps(sets: 3, reps: 10))
                }
            }
            .navigationTitle("Thư viện")
        }
    }
}

#Preview("Light") { ExerciseRowSample() }
#Preview("Dark") { ExerciseRowSample().preferredColorScheme(.dark) }
#Preview("A11y 3") { ExerciseRowSample().dynamicTypeSize(.accessibility3) }

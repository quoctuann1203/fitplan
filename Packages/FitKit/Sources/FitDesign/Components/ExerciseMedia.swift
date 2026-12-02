// Mẫu: component — media ở đầu màn chi tiết động tác (mẫu C) và Workout Player (mẫu E).
import SwiftUI

/// 4:3 frame alternating between the exercise's two key frames.
/// With Reduce Motion on it shows the first frame only.
public struct ExerciseMedia: View {
    private let frames: [Image]
    private let accessibilityLabel: String
    private let interval: TimeInterval
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// - Parameters:
    ///   - frames: start and end position images; empty shows a placeholder.
    ///   - accessibilityLabel: describes the movement, e.g. "Squat: hạ hông rồi đứng lên".
    public init(frames: [Image], accessibilityLabel: String, interval: TimeInterval = 1.2) {
        self.frames = frames
        self.accessibilityLabel = accessibilityLabel
        self.interval = interval
    }

    public var body: some View {
        Group {
            if frames.count > 1, !reduceMotion {
                TimelineView(.periodic(from: .now, by: interval)) { context in
                    let index =
                        Int(context.date.timeIntervalSinceReferenceDate / interval) % frames.count
                    frame(frames[index])
                }
            } else {
                frame(frames.first)
            }
        }
        .aspectRatio(4 / 3, contentMode: .fit)
        .frame(maxWidth: .infinity)
        .clipShape(RoundedRectangle(cornerRadius: FitRadius.card, style: .continuous))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(frames.isEmpty ? "Chưa có ảnh minh hoạ" : accessibilityLabel)
        .accessibilityAddTraits(.isImage)
    }

    private func frame(_ image: Image?) -> some View {
        ZStack {
            FitColor.fill
            if let image {
                image.resizable().scaledToFit().padding(FitSpacing.l)
                    .foregroundStyle(FitColor.textPrimary)
            } else {
                VStack(spacing: FitSpacing.s) {
                    Image(systemName: FitIcon.exercisePlaceholder).font(FitFont.sectionTitle)
                    Text("Chưa có ảnh minh hoạ").font(FitFont.caption)
                }
                .foregroundStyle(FitColor.textSecondary)
            }
        }
    }
}

private struct ExerciseMediaSample: View {
    var body: some View {
        FitScreen {
            ExerciseMedia(
                frames: [
                    Image(systemName: "figure.stand"),
                    Image(systemName: "figure.strengthtraining.functional"),
                ], accessibilityLabel: "Squat: hạ hông rồi đứng lên")
            ExerciseMedia(frames: [], accessibilityLabel: "Plank")
        }
    }
}

#Preview("Light") { ExerciseMediaSample() }
#Preview("Dark") { ExerciseMediaSample().preferredColorScheme(.dark) }
#Preview("A11y 3") { ExerciseMediaSample().dynamicTypeSize(.accessibility3) }

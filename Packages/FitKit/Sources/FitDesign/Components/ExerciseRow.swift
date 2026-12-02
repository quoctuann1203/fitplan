// Mẫu: component — hàng động tác trong mẫu B (Thư viện) và C (chi tiết buổi).
import SwiftUI

/// Exercise row: thumbnail, name, sets × reps, chevron.
/// Inside a `List` + `NavigationLink`, pass `showsChevron: false` (the system draws one).
public struct ExerciseRow: View {
    private let name: String
    private let detail: String
    private let thumbnail: Image?
    private let thumbnailURL: URL?
    private let systemImage: String?
    private let showsChevron: Bool
    @ScaledMetric(relativeTo: .body) private var thumbSize: CGFloat = 56
    @Environment(\.dynamicTypeSize) private var typeSize

    /// - Parameter detail: e.g. `FitFormat.setsReps(sets: 3, reps: 12)`.
    public init(name: String, detail: String, thumbnail: Image? = nil, showsChevron: Bool = true) {
        self.name = name
        self.detail = detail
        self.thumbnail = thumbnail
        self.thumbnailURL = nil
        self.systemImage = nil
        self.showsChevron = showsChevron
    }

    /// Row for a move with no library entry (warm-up, cool-down): an accent SF Symbol on the
    /// neutral tile instead of a photo.
    public init(name: String, detail: String, systemImage: String, showsChevron: Bool = false) {
        self.name = name
        self.detail = detail
        self.thumbnail = nil
        self.thumbnailURL = nil
        self.systemImage = systemImage
        self.showsChevron = showsChevron
    }

    /// Row for an exercise with a video: the thumbnail is the video's still frame and carries
    /// a small play badge, so the list shows at a glance which moves have a demo.
    public init(name: String, detail: String, videoThumbnailURL: URL?, showsChevron: Bool = true) {
        self.name = name
        self.detail = detail
        self.thumbnail = nil
        self.thumbnailURL = videoThumbnailURL
        self.systemImage = nil
        self.showsChevron = showsChevron
    }

    public var body: some View {
        HStack(spacing: FitSpacing.m) {
            if !typeSize.isAccessibilitySize {
                ExerciseThumbnail(image: thumbnail, url: thumbnailURL, systemImage: systemImage)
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
    var url: URL? = nil
    var systemImage: String? = nil

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: FitRadius.control, style: .continuous)
        // The fill takes the proposed size; the image is an overlay so it can never grow the frame.
        FitColor.fill
            .overlay {
                if let url {
                    AsyncImage(url: url, transaction: Transaction(animation: .easeIn)) { phase in
                        if case .success(let image) = phase {
                            image.resizable().scaledToFill()
                        } else {
                            placeholder
                        }
                    }
                    .overlay {
                        Image(systemName: FitIcon.play)
                            .font(FitFont.caption)
                            .foregroundStyle(FitColor.onMedia)
                            .padding(FitSpacing.s)
                            .fitGlass(in: Circle())
                    }
                } else if let systemImage {
                    Image(systemName: systemImage)
                        .font(FitFont.sectionTitle)
                        .foregroundStyle(FitColor.accent)
                } else if let image {
                    image.resizable().scaledToFill()
                } else {
                    placeholder
                }
            }
            .clipShape(shape)
            .accessibilityHidden(true)
    }

    private var placeholder: some View {
        Image(systemName: FitIcon.exercisePlaceholder)
            .foregroundStyle(FitColor.textSecondary)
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
                Section("Có video") {
                    ExerciseRow(
                        name: "Squat", detail: FitFormat.setsReps(sets: 3, reps: 12),
                        videoThumbnailURL: FitVideo.sampleSquat.thumbnailURL)
                    ExerciseRow(
                        name: "Hít đất", detail: FitFormat.setsReps(sets: 3, reps: 10),
                        videoThumbnailURL: FitVideo.samplePushUp.thumbnailURL)
                }
                Section("Icon (khởi động, thả lỏng)") {
                    ExerciseRow(
                        name: "Xoay khớp cổ, vai, hông, gối", detail: "60\u{00A0}giây",
                        systemImage: FitIcon.stretch)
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

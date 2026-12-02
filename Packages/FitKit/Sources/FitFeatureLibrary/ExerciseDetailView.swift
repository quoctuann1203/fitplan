// Mẫu: C (Chi tiết) — chi tiết động tác: video ở đầu, title inline, FitScreen.
// Thứ tự: video → mô tả + nhóm cơ / dụng cụ / cách đếm → các bước → nhịp thở → lỗi hay gặp → đổi bài.
import FitContent
import FitCore
import FitDesign
import SwiftUI

struct ExerciseDetailView: View {
    let exercise: Exercise
    let catalog: ExerciseCatalog

    var body: some View {
        FitScreen {
            ExerciseVideoPlayer(video: exercise.fitVideo, title: exercise.name)

            FitCard {
                Text(exercise.summary).font(FitFont.body).foregroundStyle(FitColor.textPrimary)
                Divider()
                fact(FitIcon.exercise, "Nhóm cơ", exercise.muscles.joined(separator: ", "))
                fact(
                    FitIcon.equipment, "Dụng cụ",
                    exercise.equipment.isEmpty
                        ? "Không cần" : exercise.equipment.map(\.title).joined(separator: ", "))
                fact(FitIcon.duration, "Cách đếm", exercise.countText)
            }

            SectionHeader("Các bước")
            FitCard { FitStepList(exercise.steps) }

            SectionHeader("Nhịp thở")
            FitCard {
                Label {
                    Text(exercise.breathing).foregroundStyle(FitColor.textPrimary)
                } icon: {
                    Image(systemName: FitIcon.breathing).foregroundStyle(FitColor.accent)
                }
                .font(FitFont.body)
            }

            SectionHeader("Lỗi hay gặp")
            FitCard {
                ForEach(Array(exercise.mistakes.enumerated()), id: \.offset) { index, item in
                    if index > 0 { Divider() }
                    VStack(alignment: .leading, spacing: FitSpacing.s) {
                        Label {
                            Text(item.mistake).foregroundStyle(FitColor.textPrimary)
                        } icon: {
                            Image(systemName: FitIcon.mistake).foregroundStyle(FitColor.warning)
                        }
                        .font(FitFont.cardTitle)
                        Label {
                            Text(item.fix).foregroundStyle(FitColor.textSecondary)
                        } icon: {
                            Image(systemName: FitIcon.fix).foregroundStyle(FitColor.positive)
                        }
                        .font(FitFont.body)
                    }
                    .accessibilityElement(children: .combine)
                    .accessibilityLabel("Lỗi: \(item.mistake) Cách sửa: \(item.fix)")
                }
            }

            let easier = catalog.easier(than: exercise)
            let harder = catalog.harder(than: exercise)
            if easier != nil || harder != nil {
                SectionHeader("Đổi bài")
                FitCard {
                    if let easier { swapLink(easier, label: "Dễ hơn", icon: FitIcon.easier) }
                    if easier != nil && harder != nil { Divider() }
                    if let harder { swapLink(harder, label: "Khó hơn", icon: FitIcon.harder) }
                }
            }
        }
        .navigationTitle(exercise.name)
        #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
        #endif
    }

    private func fact(_ icon: String, _ label: String, _ value: String) -> some View {
        ViewThatFits(in: .horizontal) {
            HStack(alignment: .firstTextBaseline, spacing: FitSpacing.s) {
                Label(label, systemImage: icon).foregroundStyle(FitColor.textSecondary)
                Spacer(minLength: FitSpacing.s)
                Text(value).foregroundStyle(FitColor.textPrimary).multilineTextAlignment(.trailing)
            }
            VStack(alignment: .leading, spacing: FitSpacing.xs) {
                Label(label, systemImage: icon).foregroundStyle(FitColor.textSecondary)
                Text(value).foregroundStyle(FitColor.textPrimary)
            }
        }
        .font(FitFont.body)
        .accessibilityElement(children: .combine)
    }

    private func swapLink(_ other: Exercise, label: String, icon: String) -> some View {
        NavigationLink {
            ExerciseDetailView(exercise: other, catalog: catalog)
        } label: {
            ExerciseRow(
                name: other.name, detail: label,
                videoThumbnailURL: other.video.youTubeVideo?.thumbnailURL)
        }
        .buttonStyle(.plain)
        .accessibilityHint("\(label): mở \(other.name)")
    }
}

extension Exercise {
    /// Player input; nil when the authored link is not a valid YouTube link.
    var fitVideo: FitVideo? {
        guard let video = video.youTubeVideo else { return nil }
        let origin = "https://\((Bundle.main.bundleIdentifier ?? "fitplan.app").lowercased())"
        return FitVideo(
            embedURL: video.embedURL(origin: origin), thumbnailURL: video.thumbnailURL,
            watchURL: video.watchURL, credit: self.video.credit)
    }

    /// "Đếm lần, mỗi bên", "Giữ theo giây"
    var countText: String {
        let base = measure == .reps ? "Đếm lần" : "Giữ theo giây"
        return perSide ? "\(base), mỗi\(FitFormat.unitSpace)bên" : base
    }
}

#if DEBUG
    private struct ExerciseDetailSample: View {
        let id: String
        let catalog = try! ExerciseCatalog.bundled()  // Preview only.

        var body: some View {
            NavigationStack {
                ExerciseDetailView(exercise: catalog.exercise(id: id)!, catalog: catalog)
            }
        }
    }

    #Preview("Light") { ExerciseDetailSample(id: "push-up") }
    #Preview("Dark") { ExerciseDetailSample(id: "reverse-lunge").preferredColorScheme(.dark) }
    #Preview("A11y 3") { ExerciseDetailSample(id: "push-up").dynamicTypeSize(.accessibility3) }
#endif

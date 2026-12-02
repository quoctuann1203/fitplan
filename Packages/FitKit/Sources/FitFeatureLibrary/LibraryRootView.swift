// Mẫu: B (Danh sách) — Thư viện động tác: List insetGrouped theo kiểu chuyển động, tìm kiếm,
// lọc nhóm cơ / dụng cụ bằng Menu trên toolbar. Không phải tab: push từ tab Lịch (title inline).
// Với `exerciseID` thì hiện thẳng chi tiết động tác (mẫu C), dùng khi bấm ExerciseRow ở nơi khác.
import FitContent
import FitDesign
import SwiftUI

/// Root view of the Library feature — the only public symbol of this module.
/// Push it inside a `NavigationStack`: the list, or one exercise's detail.
public struct LibraryRootView: View {
    private let content: ContentBundle
    private let exerciseID: String?

    /// - Parameter exerciseID: show this exercise's detail instead of the list.
    public init(content: ContentBundle, exerciseID: String? = nil) {
        self.content = content
        self.exerciseID = exerciseID
    }

    public var body: some View {
        if let exerciseID {
            if let exercise = content.exercises.exercise(id: exerciseID) {
                ExerciseDetailView(exercise: exercise, catalog: content.exercises)
            } else {
                FitEmptyState(
                    "Không tìm thấy động tác", systemImage: FitIcon.exercise,
                    message: "Động tác này chưa có trong thư viện."
                )
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(FitColor.background)
                .navigationTitle("Động tác")
                #if os(iOS)
                    .navigationBarTitleDisplayMode(.inline)
                #endif
            }
        } else {
            ExerciseListView(catalog: content.exercises)
        }
    }
}

#if DEBUG
    private struct LibrarySample: View {
        var exerciseID: String?
        let content = try! ContentBundle.bundled()  // Preview only.

        var body: some View {
            NavigationStack { LibraryRootView(content: content, exerciseID: exerciseID) }
        }
    }

    #Preview("Light") { LibrarySample() }
    #Preview("Dark") { LibrarySample().preferredColorScheme(.dark) }
    #Preview("A11y 3") { LibrarySample().dynamicTypeSize(.accessibility3) }
    #Preview("Không tìm thấy") { LibrarySample(exerciseID: "unknown") }
#endif

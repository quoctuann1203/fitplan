// Mẫu: B (Danh sách) — danh sách động tác, search + lọc nhóm cơ / dụng cụ.
import FitContent
import FitDesign
import SwiftUI

struct ExerciseListView: View {
    let catalog: ExerciseCatalog

    @State private var query = ""
    @State private var muscle: String?
    @State private var equipment: EquipmentFilter?

    private var muscles: [String] {
        Set(catalog.exercises.flatMap(\.muscles)).sorted {
            $0.compare($1, locale: Locale(identifier: "vi_VN")) == .orderedAscending
        }
    }

    private var filtered: [Exercise] {
        catalog.exercises.filter { exercise in
            (muscle.map(exercise.muscles.contains) ?? true)
                && (equipment?.matches(exercise) ?? true)
                && (query.isEmpty || exercise.name.localizedCaseInsensitiveContains(query)
                    || exercise.summary.localizedCaseInsensitiveContains(query))
        }
    }

    private var isFiltering: Bool { muscle != nil || equipment != nil }

    var body: some View {
        let groups = Exercise.Pattern.displayOrder.compactMap { pattern in
            let items = filtered.filter { $0.pattern == pattern }.sorted { $0.name < $1.name }
            return items.isEmpty ? nil : (pattern, items)
        }
        List {
            ForEach(groups, id: \.0) { pattern, exercises in
                Section(pattern.title) {
                    ForEach(exercises) { exercise in
                        NavigationLink {
                            ExerciseDetailView(exercise: exercise, catalog: catalog)
                        } label: {
                            ExerciseRow(
                                name: exercise.name, detail: exercise.rowDetail,
                                videoThumbnailURL: exercise.video.youTubeVideo?.thumbnailURL,
                                showsChevron: false)
                        }
                    }
                }
            }
        }
        #if os(iOS)
            .listStyle(.insetGrouped)
        #endif
        .overlay {
            if groups.isEmpty {
                FitEmptyState(
                    "Không có động tác phù hợp", systemImage: FitIcon.exercise,
                    message: catalog.exercises.isEmpty
                        ? "Thư viện chưa có động tác nào."
                        : "Thử từ khoá khác hoặc bỏ bộ lọc.",
                    actionTitle: isFiltering ? "Bỏ lọc" : nil
                ) {
                    muscle = nil
                    equipment = nil
                }
            }
        }
        #if os(iOS)
            // Always visible: on a pushed screen the default drawer hides until pulled down.
            .searchable(
                text: $query, placement: .navigationBarDrawer(displayMode: .always),
                prompt: "Tìm động tác")
        #else
            .searchable(text: $query, prompt: "Tìm động tác")
        #endif
        .navigationTitle("Thư viện")
        #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
        #endif
        .toolbar { ToolbarItem(placement: .primaryAction) { filterMenu } }
    }

    private var filterMenu: some View {
        Menu {
            Picker("Nhóm cơ", selection: $muscle) {
                Text("Mọi nhóm cơ").tag(String?.none)
                ForEach(muscles, id: \.self) { Text($0).tag(String?.some($0)) }
            }
            .pickerStyle(.menu)
            Picker("Dụng cụ", selection: $equipment) {
                Text("Mọi dụng cụ").tag(EquipmentFilter?.none)
                ForEach(EquipmentFilter.allCases, id: \.self) {
                    Text($0.title).tag(EquipmentFilter?.some($0))
                }
            }
            .pickerStyle(.menu)
            if isFiltering {
                Button("Bỏ lọc", role: .destructive) {
                    muscle = nil
                    equipment = nil
                }
            }
        } label: {
            Label("Lọc", systemImage: isFiltering ? FitIcon.filterActive : FitIcon.filter)
        }
        .accessibilityValue(isFiltering ? "Đang lọc" : "Không lọc")
    }
}

/// Equipment filter: one piece of equipment, or bodyweight only.
enum EquipmentFilter: Hashable, CaseIterable {
    case none
    case item(Exercise.Equipment)

    static let allCases: [EquipmentFilter] =
        [.none] + [.dumbbell, .band, .chair, .table].map { .item($0) }

    var title: String {
        switch self {
        case .none: "Không dụng cụ"
        case .item(let equipment): equipment.title
        }
    }

    func matches(_ exercise: Exercise) -> Bool {
        switch self {
        case .none: exercise.equipment.isEmpty
        case .item(let equipment): exercise.equipment.contains(equipment)
        }
    }
}

extension Exercise.Equipment {
    var title: String {
        switch self {
        case .dumbbell: "Tạ đơn"
        case .band: "Dây kháng lực"
        case .chair: "Ghế"
        case .table: "Bàn"
        }
    }
}

extension Exercise.Pattern {
    static let displayOrder: [Exercise.Pattern] = [
        .squat, .lunge, .hinge, .calf, .pushHorizontal, .pushVertical, .pull, .core,
    ]

    var title: String {
        switch self {
        case .squat: "Gập gối"
        case .lunge: "Chùng chân"
        case .hinge: "Gập hông"
        case .calf: "Bắp chân"
        case .pushHorizontal: "Đẩy ngang"
        case .pushVertical: "Đẩy lên"
        case .pull: "Kéo"
        case .core: "Bụng"
        }
    }
}

extension Exercise {
    /// "Đùi trước, Mông · Tạ đơn"
    var rowDetail: String {
        let gear =
            equipment.isEmpty ? "Không dụng cụ" : equipment.map(\.title).joined(separator: ", ")
        return "\(muscles.joined(separator: ", ")) · \(gear)"
    }
}

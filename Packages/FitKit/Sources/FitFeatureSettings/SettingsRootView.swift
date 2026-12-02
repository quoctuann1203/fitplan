// Mẫu: B (Danh sách) — tab Cài đặt: NavigationStack, List insetGrouped, large title.
// Hồ sơ và lịch tập chỉ xem (sửa sẽ là sheet mẫu D ở việc sau).
import FitData
import FitDesign
import SwiftData
import SwiftUI

/// Root view of the Settings feature — the only public symbol of this module.
public struct SettingsRootView: View {
    @State private var path: [Route]
    @Query(sort: \UserProfile.createdAt) private var profiles: [UserProfile]

    public init() {
        #if DEBUG
            _path = State(initialValue: DesignGalleryLaunch.section == nil ? [] : [.designGallery])
        #else
            _path = State(initialValue: [])
        #endif
    }

    public var body: some View {
        NavigationStack(path: $path) {
            List {
                if let profile = profiles.first {
                    profileSection(profile)
                    scheduleSection(profile)
                } else {
                    Section {
                        Label(
                            "Chưa có hồ sơ. Hoàn tất phần thiết lập để thấy thông tin ở đây.",
                            systemImage: FitIcon.info
                        )
                        .font(FitFont.body)
                        .foregroundStyle(FitColor.textSecondary)
                    }
                }

                Section {
                    LabeledContent {
                        Text("YouTube")
                    } label: {
                        Label("Video động tác", systemImage: FitIcon.video)
                    }
                    LabeledContent {
                        Text(verbatim: Self.appVersion)
                    } label: {
                        Label("Phiên bản", systemImage: FitIcon.info)
                    }
                } header: {
                    Text("Giới thiệu")
                } footer: {
                    Text(
                        "Video hướng dẫn phát từ YouTube và cần kết nối mạng. Số đo chỉ lưu trên máy."
                    )
                }

                #if DEBUG
                    Section {
                        NavigationLink(value: Route.designGallery) {
                            Label("Design Gallery", systemImage: FitIcon.designGallery)
                        }
                    } header: {
                        Text("Nhà phát triển")
                    } footer: {
                        Text("Chỉ có trong bản DEBUG.")
                    }
                #endif
            }
            #if os(iOS)
                .listStyle(.insetGrouped)
            #endif
            .font(FitFont.body)
            .navigationTitle("Cài đặt")
            .navigationDestination(for: Route.self) { route in
                switch route {
                case .designGallery:
                    #if DEBUG
                        DesignGallery()
                    #else
                        EmptyView()
                    #endif
                }
            }
        }
    }

    private func profileSection(_ profile: UserProfile) -> some View {
        Section("Hồ sơ") {
            LabeledContent("Năm sinh") { Text(verbatim: String(profile.birthYear)) }
            LabeledContent("Chiều cao") {
                Text(FitFormat.length(profile.heightCm))
            }
            LabeledContent("Bắt đầu chương trình") {
                Text(FitFormat.day(profile.programStartDate))
            }
        }
    }

    private func scheduleSection(_ profile: UserProfile) -> some View {
        Section("Lịch tập") {
            LabeledContent("Ngày tập") { Text(Self.weekdayList(profile.weekdays)) }
            LabeledContent("Mỗi buổi") { Text(FitFormat.minutes(profile.sessionMinutes)) }
            LabeledContent("Giờ nhắc") {
                Text(Self.time(hour: profile.reminderHour, minute: profile.reminderMinute))
            }
        }
    }

    /// Monday-first short names: [2, 4, 6] → "T2, T4, T6"; Sunday (1) last as "CN".
    static func weekdayList(_ weekdays: [Int]) -> String {
        weekdays
            .sorted { ($0 + 5) % 7 < ($1 + 5) % 7 }
            .map { $0 == 1 ? "CN" : "T\($0)" }
            .joined(separator: ", ")
    }

    static func time(hour: Int, minute: Int) -> String {
        let calendar = Calendar.current
        let date =
            calendar.date(bySettingHour: hour, minute: minute, second: 0, of: .now) ?? .now
        return FitFormat.time(date, calendar: calendar)
    }

    static var appVersion: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "—"
    }
}

private enum Route: Hashable {
    case designGallery
}

#Preview("Light") {
    SettingsRootView().modelContainer(SampleData.makePreviewContainer())
}
#Preview("Dark") {
    SettingsRootView().modelContainer(SampleData.makePreviewContainer())
        .preferredColorScheme(.dark)
}
#Preview("A11y 3") {
    SettingsRootView().modelContainer(SampleData.makePreviewContainer())
        .dynamicTypeSize(.accessibility3)
}
#Preview("Chưa có hồ sơ") {
    SettingsRootView().modelContainer(try! makeContainer(inMemory: true))  // Preview only.
}

# FitPlan iOS — hướng dẫn cho Claude Code

App iOS cá nhân: chương trình tập tại nhà 12 tuần cho người skinny fat (giảm mỡ + tăng cơ), lịch tập từng ngày, hướng dẫn động tác, nhắc tập, đo chỉ số đầu vào/đầu ra. Một người dùng, không backend, không phát hành App Store.

Tài liệu nghiệp vụ và kế hoạch kỹ thuật đầy đủ nằm trong doc "FitPlan iOS" (tab "Kế hoạch kỹ thuật"). File này là bản tóm tắt các quyết định đã chốt — làm theo, không tự đổi.

## Stack (đã chốt)
- Swift 6 (strict concurrency), SwiftUI, iOS 17+, chỉ iPhone, chỉ màn dọc.
- SwiftData với `VersionedSchema` + `SchemaMigrationPlan` ngay từ V1. Không sửa thẳng schema cũ: thêm `SchemaV2` + migration stage.
- Swift Charts, UserNotifications, BackgroundTasks. HealthKit/Widget/Live Activity để v1.1.
- Không thêm thư viện bên thứ ba nếu chưa hỏi.
- Test bằng Swift Testing (`@Test`, `#expect`). Format bằng swift-format.

## Cấu trúc repo
```
App/                     # target Xcode mỏng: FitPlanApp, AppContainer (DI), RootTabView
Packages/FitKit/         # 1 Package.swift, nhiều target
  Sources/FitCore        # chỉ Foundation: công thức, ProgramEngine, ProgressionRules, PlayerState, ReminderPlanner
  Sources/FitContent     # nạp JSON từ BundledContent (copy từ content/build, KHÔNG sửa tay)
  Sources/FitData        # @Model, schema, migration, repository
  Sources/FitReminders   # NotificationScheduler, BGAppRefreshTask
  Sources/FitDesign      # màu, font, component dùng chung
  Sources/FitFeature*    # Onboarding, Today, Workout, Library, Schedule, Progress, Settings
  Tests/                 # FitCoreTests, FitContentTests, FitDataTests
content/                 # nguồn duy nhất của dữ liệu bài tập: schema/, exercises/, programs/, build/ (video: link YouTube trong JSON)
scripts/                 # generate_exercise.py, validate_content.py, build_content.sh
```

## Quy tắc kiến trúc
- Phụ thuộc một chiều: App → Feature → Data/Content/Reminders → Core.
- Feature KHÔNG import lẫn nhau; App ghép điều hướng.
- `FitCore` không import SwiftUI, SwiftData, UIKit. Mọi logic nhận `Date`/`Calendar` từ ngoài vào để test được.
- Package khai báo `platforms: [.iOS(.v17), .macOS(.v14)]` để `swift test` chạy trên Mac; code UIKit bọc trong `#if canImport(UIKit)`.
- Mỗi Feature chỉ public một View gốc; còn lại `internal`.
- BMI, WHtR tính khi hiển thị; % mỡ được lưu lại tại thời điểm đo.
- Hẹn giờ trong Workout Player lưu `endsAt`, không đếm bằng Timer.
- Thông báo: id có tiền tố `fitplan.`, chỉ lên lịch 14 ngày tới, tối đa 2/ngày, không trước 7:00 / sau 22:00.

## Công thức (kiểm bằng test)
- BMI = kg / m². Phân loại chuẩn châu Á: <18.5, 18.5–22.9, 23–24.9, ≥25.
- % mỡ US Navy (nam, cm): 495 / (1.0324 − 0.19077·log10(eo − cổ) + 0.15456·log10(cao)) − 450.
- BMR Mifflin–St Jeor (nam): 10·kg + 6.25·cm − 5·tuổi + 5. TDEE = BMR × 1.375.
- Ca test chuẩn: 69 kg / 168 cm → BMI 24.4; eo 84, cổ 37, cao 168 → ≈ 18.1%; 26 tuổi → BMR 1615.

## Lệnh
- `make test`   → `cd Packages/FitKit && swift test`
- `make content` → validate + build nội dung vào FitContent/BundledContent
- `make check`  → format + test (chạy trước mỗi commit)
- Build app: `xcodebuild -scheme FitPlan -destination 'platform=iOS Simulator,name=iPhone 16,OS=18.6' build`

## Cách làm việc
- Làm theo backlog tuần trong tài liệu; mỗi lần một nhóm việc nhỏ, chạy `make test` trước khi báo xong.
- Viết test cho mọi thứ trong FitCore trước hoặc cùng lúc với code.
- Nội dung động tác có `"reviewed": false` không được đưa vào build.
- Không commit API key; dùng biến môi trường / `.env` (đã gitignore).
- Commit nhỏ, message tiếng Anh dạng `feat(core): add BMI calculator`.

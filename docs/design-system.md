# FitPlan Design System

Nguồn sự thật duy nhất cho giao diện FitPlan. Mọi màn hình chỉ được dựng từ token và component trong module `FitDesign`. Không màn hình nào tự đặt màu, cỡ chữ, khoảng cách, bo góc hay tự vẽ nút riêng.

## 1. Tinh thần

- **Native iOS trước tiên**: tab bar, navigation stack, sheet, list inset grouped, SF Symbols, Dynamic Type, Dark Mode. Không hamburger menu, không header tự vẽ thay navigation bar.
- **Bình tĩnh, rõ ràng, tập trung vào con số**: nền hệ thống, một màu nhấn duy nhất, số liệu to và dễ đọc, ít trang trí.
- **Một thao tác chính mỗi màn**: nút chính luôn ở cùng vị trí (thanh hành động đáy màn hình), cùng kiểu.

## 2. Token

### Màu (`FitColor`)
| Token | Light | Dark | Dùng cho |
| --- | --- | --- | --- |
| `accent` | #0E9F6E | #34D399 | Nút chính, trạng thái đang chọn, link, vòng tiến độ. Màu nhấn DUY NHẤT |
| `onAccent` | #FFFFFF | #05261A | Chữ/icon trên nền `accent` (dark: chữ tối vì trắng trên #34D399 chỉ ~1,9:1) |
| `background` | systemGroupedBackground | systemGroupedBackground | Nền màn hình |
| `surface` | secondarySystemGroupedBackground | secondarySystemGroupedBackground | Nền thẻ, ô |
| `textPrimary` | label | label | Chữ chính |
| `textSecondary` | secondaryLabel | secondaryLabel | Chữ phụ, đơn vị |
| `separator` | separator | separator | Đường kẻ |
| `fill` | tertiarySystemFill | tertiarySystemFill | Rãnh vòng tiến độ, ô chờ ảnh, nút bị tắt |
| `positive` | systemGreen | systemGreen | Chỉ số tiến bộ theo hướng tốt |
| `warning` | systemOrange | systemOrange | Cảnh báo (WHtR ≥ 0,5, deload) |
| `negative` | systemRed | systemRed | Hành động xoá, chỉ số xấu đi |
| `chartWaist` | = accent | = accent | Đường vòng eo (chỉ số chính) |
| `chartWeight` | systemIndigo | systemIndigo | Đường cân nặng |
| `chartBodyFat` | systemOrange | systemOrange | % mỡ |

Quy tắc: không dùng `Color(red:...)` hay `.blue`, `.green`... trong Feature. Chữ thân bài không tô màu. Màu "tốt/xấu" luôn đi kèm mũi tên hoặc dấu +/− (không chỉ dựa vào màu).

### Chữ (`FitFont`)
Dùng text style của hệ thống để theo Dynamic Type.
| Token | Style | Dùng cho |
| --- | --- | --- |
| `screenTitle` | navigationTitle (large) | Tiêu đề màn gốc của tab |
| `sectionTitle` | .title3.weight(.semibold) | Tiêu đề nhóm trong màn |
| `cardTitle` | .headline | Tiêu đề thẻ |
| `body` | .body | Nội dung |
| `caption` | .footnote, textSecondary | Ghi chú, đơn vị, nhãn phụ |
| `metricHero` | .system(.largeTitle, design: .rounded).bold().monospacedDigit() | Số lớn: giờ nghỉ, chỉ số chính |
| `metricValue` | .system(.title2, design: .rounded).weight(.semibold).monospacedDigit() | Số trong MetricCard |
| `metricUnit` | .subheadline, textSecondary | Đơn vị cạnh số |

### Khoảng cách (`FitSpacing`)
`xs 4 · s 8 · m 12 · l 16 · xl 24 · xxl 32`. Lề ngang màn hình = `l` (16). Khoảng giữa các thẻ = `m` (12). Khoảng giữa các nhóm = `xl` (24).

### Bo góc (`FitRadius`)
`card 16` · `control 12` · `chip` = Capsule. Luôn dùng `.continuous`.

### Kích thước (`FitSize`)
Vùng chạm tối thiểu 44×44 pt (`minTapTarget`). Nút chính cao tối thiểu 50 pt (`buttonHeight`), rộng full.

### Định dạng số và ngày (`FitFormat`)
Locale `vi_VN`: `69,0 kg`, `84 cm`, `18,1%`, `1.920 kcal`, ngày `T2, 8/12`, giờ `18:30`. Mọi chỗ hiển thị số đều đi qua `FitFormat`, không tự `String(format:)`.

### Icon
SF Symbols, cỡ theo chữ bên cạnh. Bộ icon cố định:
| Ý nghĩa | Symbol |
| --- | --- |
| Tab Hôm nay | figure.strengthtraining.traditional |
| Tab Lịch | calendar |
| Tab Tiến trình | chart.line.uptrend.xyaxis |
| Tab Cài đặt | gearshape |
| Cân nặng | scalemass |
| Vòng eo | ruler |
| % mỡ | percent |
| Thời lượng | clock |
| Hoàn thành | checkmark.circle.fill |
| Bỏ lỡ | xmark.circle |
| Deload | arrow.down.circle |
| Test thể lực | stopwatch |
| Nghỉ | pause.circle |
| Ảnh tiến trình | camera |
| BMI | figure.arms.open |
| Năng lượng (BMR, TDEE, calo) | flame |
| Đạm | fork.knife |
| Mục tiêu | target |
| Sức khoẻ (PAR-Q) | heart.text.square |
| Thông tin, ghi chú | info.circle |
| Động tác (chung) | figure.mixed.cardio |
| Chưa có ảnh động tác | photo |
| Mở chi tiết | chevron.right |
| Đóng (mẫu E) | xmark |
| Quay lại bước trước (luồng mẫu E) | chevron.left |
| Tăng / Giảm / Không đổi | arrowtriangle.up.fill / arrowtriangle.down.fill / equal |
| Lỗi | exclamationmark.triangle |
| Design Gallery (DEBUG) | paintpalette |
Thêm icon mới thì bổ sung vào bảng này trước.

## 3. Component (module `FitDesign`)

Chỉ dùng những component này. Thiếu thì thêm vào `FitDesign` + `DesignGallery` trước, rồi mới dùng trong Feature.

| Component | Mô tả |
| --- | --- |
| `FitScreen` | Khung màn kiểu thẻ: ScrollView, nền `background`, lề `l`, khoảng cách thẻ `m` |
| `FitCard` | Thẻ nền `surface`, bo `card`, padding `l` |
| `SectionHeader` | Tiêu đề nhóm + nút phụ tuỳ chọn ("Xem tất cả") |
| `MetricCard` | Icon + nhãn + giá trị + đơn vị + thay đổi (▲/▼ có màu) + ghi chú tuỳ chọn (phân loại, hoặc cảnh báo có icon) |
| `MetricGrid` | Lưới 2 cột MetricCard, tự chuyển 1 cột khi chữ lớn |
| `PrimaryButton` | Nút chính full width, nền accent, chữ trắng, `.borderedProminent` style tuỳ biến |
| `SecondaryButton` | Viền/tint accent, cùng kích thước PrimaryButton |
| `BottomActionBar` | `safeAreaInset(edge: .bottom)` chứa 1 PrimaryButton (+ tối đa 1 SecondaryButton) |
| `FitChip` | Nhãn capsule: Deload, Test, Hoàn thành, Bỏ lỡ |
| `ProgressRing` | Vòng tiến độ (buổi trong tuần, % đạt mục tiêu) |
| `CircularTimer` | Hẹn giờ nghỉ theo `endsAt`, số ở giữa dùng `metricHero` |
| `WorkoutCard` | Thẻ buổi tập: tên, thời lượng, số bài, chip trạng thái |
| `ExerciseRow` | Hàng động tác: ảnh nhỏ, tên, hiệp × rep, chevron |
| `ExerciseMedia` | Khung ảnh 2 khung luân phiên, tỉ lệ 4:3, bo `card` |
| `MeasurementField` | Ô nhập số có đơn vị, bàn phím decimalPad, nút Xong |
| `RPEPicker` | Chọn mức mệt 1–10, mô tả ngắn mỗi mức |
| `StepProgressBar` | Thanh tiến độ các bước + "Bước x/y" (luồng nhiều bước mẫu E) |
| `WeekdayPicker` | Chọn thứ tập (T2…CN), khoá khi đủ số ngày |
| `FitEmptyState` | Bọc `ContentUnavailableView` + 1 nút hành động |
| `FitErrorState` | Lỗi + nút Thử lại |
| `ComparisonRow` | Trước → Sau → Chênh lệch (màn Kết quả) |
| `FitChartCard` | FitCard chứa Swift Charts với trục, chú thích, màu chart token |

`DesignGallery` (chỉ bản DEBUG, tạm mở từ tab Cài đặt › Nhà phát triển) hiển thị mọi component ở mọi trạng thái — để so và kiểm tra đồng nhất.

## 4. Mẫu màn hình

Mỗi màn PHẢI thuộc đúng một mẫu dưới đây.

| Mẫu | Cấu trúc | Màn áp dụng |
| --- | --- | --- |
| **A. Tab gốc dạng thẻ** | NavigationStack, large title, `FitScreen` chứa các FitCard | Hôm nay, Tiến trình, Hồ sơ xuất phát, Kết quả |
| **B. Danh sách** | NavigationStack, `List(.insetGrouped)`, hàng chuẩn có chevron, search nếu nhiều mục | Lịch, Thư viện, Cài đặt, Lịch sử buổi tập |
| **C. Chi tiết** | Push từ A/B, title inline, `FitScreen`, media ở đầu, BottomActionBar nếu có hành động | Chi tiết động tác, chi tiết buổi, so sánh ảnh |
| **D. Nhập liệu (sheet)** | `.sheet`, NavigationStack, Huỷ trái / Lưu phải, `Form` insetGrouped dùng MeasurementField | Check-in tuần, sửa hồ sơ, dời buổi |
| **E. Toàn màn hình tập trung** | `.fullScreenCover`, không tab bar, nút đóng (xmark) trái trên, nội dung giữa, BottomActionBar | Onboarding, Workout Player, test thể lực, chụp ảnh |

Điều hướng: tab bar 4 tab cố định; mỗi tab một NavigationStack riêng; không push từ tab này sang tab khác (dùng deep link/đổi tab).

## 5. Trạng thái và tương tác

- Mọi màn có dữ liệu phải có trạng thái rỗng (`FitEmptyState`), và lỗi (`FitErrorState`) nếu có thể lỗi.
- Xoá dữ liệu: confirmationDialog, nút xoá màu đỏ, có Huỷ.
- Haptic chỉ khi: xong hiệp (light), xong buổi (success), hết giờ nghỉ (warning). Không haptic khi bấm thường.
- Animation: mặc định hệ thống; tôn trọng Reduce Motion.
- Quyền (thông báo, camera): màn giải thích ngắn (mẫu E) trước khi hệ thống hỏi; bị từ chối thì app vẫn dùng được và có nút mở Cài đặt.

## 6. Văn phong

Tiếng Việt, ngắn, xưng "bạn", động từ ở nút ("Bắt đầu", "Lưu", "Xong hiệp"). Không dùng dấu chấm than ở mọi câu. Đơn vị luôn có. Không thuật ngữ tiếng Anh khi có từ Việt thông dụng (giữ nguyên tên động tác).

## 7. Tiếp cận

VoiceOver label cho mọi nút chỉ có icon và cho biểu đồ (tóm tắt xu hướng bằng lời). Tương phản chữ ≥ 4,5:1. Layout không vỡ ở cỡ chữ Accessibility lớn nhất (cho phép xuống dòng, MetricGrid về 1 cột).

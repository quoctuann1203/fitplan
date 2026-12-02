---
name: fitplan-ui
description: Bắt buộc dùng mỗi khi tạo, sửa hoặc review bất kỳ màn hình, view, component SwiftUI nào trong FitPlan. Giữ UI đồng nhất theo docs/design-system.md và chuẩn iOS native.
---

# FitPlan UI

Mục tiêu: mọi màn hình trong FitPlan trông và hoạt động như cùng một app. Không màn nào có kiểu riêng.

## Trước khi viết UI
1. Đọc `docs/design-system.md` (token, component, 5 mẫu màn A–E).
2. Xem các component hiện có trong `Packages/FitKit/Sources/FitDesign` và `DesignGallery`.
3. Xác định màn đang làm thuộc mẫu nào (A Tab gốc dạng thẻ, B Danh sách, C Chi tiết, D Nhập liệu sheet, E Toàn màn hình). Ghi tên mẫu trong comment đầu file View.
4. Liệt kê component sẽ dùng. Nếu thiếu: thêm vào FitDesign + DesignGallery + Preview TRƯỚC, rồi mới dùng.

## Khi viết UI — luật cứng
- Chỉ dùng `FitColor`, `FitFont`, `FitSpacing`, `FitRadius`, `FitFormat` và component FitDesign. Cấm trong module Feature: `Color(red:)`, `Color.blue/green/...`, `.font(.system(size:))`, số padding/cornerRadius viết tay, `String(format:)` cho số hiển thị.
- Một thao tác chính mỗi màn, đặt trong `BottomActionBar`.
- Native iOS: NavigationStack trong từng tab; large title ở màn gốc, inline ở màn con; sheet có Huỷ trái/Lưu phải; fullScreenCover chỉ cho mẫu E; không hamburger, không header tự vẽ; không phá vuốt-để-quay-lại.
- Văn bản tiếng Việt theo mục Văn phong; số qua `FitFormat` (vi_VN).
- Mỗi màn có trạng thái rỗng/lỗi bằng `FitEmptyState`/`FitErrorState` khi có dữ liệu.
- VoiceOver label cho nút chỉ có icon và cho biểu đồ.
- Mỗi View có `#Preview` với dữ liệu mẫu, kèm Preview Dark Mode và cỡ chữ `.accessibility3`.

## Sau khi viết UI — tự kiểm tra
Chạy grep trong các thư mục `FitFeature*` và báo kết quả:
```
grep -rnE "Color\((red|.*hue)|Color\.(blue|green|red|orange|purple|yellow|pink|gray)|\.font\(\.system\(size|cornerRadius\([0-9]|padding\([0-9]|String\(format" Packages/FitKit/Sources/FitFeature*
```
Kết quả phải rỗng (ngoại lệ phải có comment giải thích).

Rồi kiểm tra bằng simulator hoặc Preview, báo rõ cái nào đã xem thật:
1. iPhone SE (nhỏ) và iPhone Pro Max (lớn).
2. Light và Dark.
3. Cỡ chữ Accessibility lớn nhất cho màn chính.
4. Trạng thái rỗng / lỗi / có dữ liệu.
5. So với một màn cùng mẫu đã có: cùng lề, cùng kiểu thẻ, cùng vị trí nút chính.

Không nói "đã kiểm tra" nếu chỉ đọc code. Sửa mọi lệch trong một lượt rồi kiểm lại.

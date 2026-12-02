---
name: fitplan-ui
description: Bắt buộc dùng mỗi khi tạo, sửa hoặc review bất kỳ màn hình, view, component SwiftUI nào trong FitPlan (Feature, FitDesign, App). Giữ UI đồng nhất theo docs/design-system.md, chuẩn iOS native, và tự kiểm bằng grep + 1 simulator.
---

# FitPlan UI

Mục tiêu: mọi màn trông và hoạt động như cùng một app. Nguồn sự thật: `docs/design-system.md` (token, component, icon, mẫu màn A–E). Skill này chỉ nói cách làm và cách kiểm.

## 1. Trước khi viết
1. Đọc `docs/design-system.md` và lướt `Packages/FitKit/Sources/FitDesign` (Components, Tokens, `Gallery/DesignGallery.swift`).
2. Chọn mẫu màn (A thẻ · B danh sách · C chi tiết · D sheet · E toàn màn hình). Ghi ở comment đầu file: `// Mẫu: B (Danh sách) — <màn>: <cấu trúc, thứ tự nội dung>`.
3. Liệt kê component, icon, định dạng số cần dùng. Thiếu thì thêm theo thứ tự: bảng trong `docs/design-system.md` → `FitIcon`/`FitFormat` (+ test trong `FitDesignTests`)/component (+ 3 Preview) → `DesignGallery` (section mới + `sectionIDs` + `scripts/screenshot_design_gallery.sh`). Rồi mới dùng trong Feature.

## 2. Luật cứng
**Token** — trong Feature và App chỉ dùng `FitColor`, `FitFont`, `FitSpacing`, `FitRadius`, `FitSize`, `FitFormat`, `FitIcon` và component FitDesign. Không màu hệ thống trực tiếp, không font/số padding/bo góc viết tay, không tên SF Symbol dạng chuỗi, không `String(format:)`. Số + đơn vị nối bằng `FitFormat.unitSpace`.

**Kiến trúc** — Feature không import Feature khác; mỗi Feature chỉ public một View gốc. Màn của Feature khác (chi tiết buổi, chi tiết động tác, Thư viện) nhận qua closure `(ID) -> AnyView` do `App/RootTabView.swift` ghép. Nội dung bài tập nhận qua `ContentBundle`, không tự nạp JSON trong View.

**Điều hướng native**
- Mỗi tab một `NavigationStack`, màn gốc large title; màn push dùng title inline (`.navigationBarTitleDisplayMode(.inline)` trong `#if os(iOS)`).
- Một thao tác chính mỗi màn trong `.bottomActionBar(...)`; màn không có hành động thì không có thanh.
- Sheet (D): Huỷ trái / Lưu phải. `fullScreenCover` chỉ cho E. Không header tự vẽ, không hamburger, không chặn vuốt quay lại.

**Mẹo đã gặp (đừng lặp lỗi)**
- API chỉ có trên iOS (`.listStyle(.insetGrouped)`, `.navigationBarTitleDisplayMode`, `.navigationBarDrawer`) phải bọc `#if os(iOS)`: `make test` build cả macOS.
- `NavigationLink` trong `FitCard` cần `.buttonStyle(.plain)`; trong `List` hệ thống tự vẽ chevron → `ExerciseRow(..., showsChevron: false)`.
- `.searchable` trên màn push: `placement: .navigationBarDrawer(displayMode: .always)`, nếu không ô tìm kiếm bị ẩn.
- `ScrollViewReader.scrollTo` tới header của section làm header khuất dưới thanh điều hướng → cuộn tới hàng cuối của nhóm trước.
- Shape có `stroke` vẽ tràn nửa nét ra ngoài khung → `.inset(by: lineWidth / 2)`.
- Layout ngang phải có đường lui ở cỡ chữ lớn: `ViewThatFits` hoặc `AnyLayout` theo `dynamicTypeSize.isAccessibilitySize`.

**Trạng thái, tiếp cận, văn phong**
- Màn có dữ liệu: `FitEmptyState` khi rỗng, `FitErrorState` khi có thể lỗi.
- VoiceOver label cho nút chỉ có icon, cho vòng tiến độ và biểu đồ; gộp hàng bằng `.accessibilityElement(children: .combine)`.
- Tiếng Việt ngắn, xưng "bạn", động từ ở nút, không dấu chấm than; giữ tên tiếng Anh của động tác.

**Preview** — mỗi View: `Light`, `Dark`, `A11y 3` (`.dynamicTypeSize(.accessibility3)`), thêm `Rỗng`/`Ngày nghỉ`… nếu có. Dữ liệu: `SampleData.makePreviewContainer(program: content.defaultProgram, trainsToday:)` và `try! ContentBundle.bundled()  // Preview only.`, bọc trong `#if DEBUG`.

## 3. Tự kiểm (bắt buộc, báo kết quả thật)
**a. Grep** — phải rỗng (ngoại lệ có comment giải thích ngay dòng đó):
```bash
grep -rnE 'Color\((red|white|.*hue)|Color\.(white|black|blue|green|red|orange|purple|yellow|pink|gray|mint|teal|indigo|cyan|brown)|\.(foregroundStyle|foregroundColor|tint|background)\(\.(white|black|blue|green|red|orange|purple|yellow|pink|gray)\b|\.font\(\.(system|custom)\(|\.font\(\.(largeTitle|title|title2|title3|headline|subheadline|body|callout|footnote|caption|caption2)\)|(padding|spacing|cornerRadius)(\(|: ?)(\.[a-z]+, )?[1-9]|String\(format|Image\(systemName: "|systemImage: "' Packages/FitKit/Sources/FitFeature* App
```

**b. Build + test** — `make check` (lint + test) phải xanh.

**c. Simulator — một thiết bị: iPhone SE (3rd generation)** (màn nhỏ nhất lộ gần hết lỗi layout; light/dark/cỡ chữ đổi bằng `simctl`, không cần máy khác):
```bash
scripts/ui_snapshots.sh
```
Script build, cài, mở từng màn bằng launch argument DEBUG (`-sampleProgram today|rest`, `-startTab today|schedule|progress|settings`, `-onboardingPreviewStep 1-4`, `-designGallerySection <id>`) và chụp vào `build/ui-snapshots/`: light + dark cho Hôm nay, ngày nghỉ, Lịch, Cài đặt, Hồ sơ xuất phát; cỡ chữ lớn nhất (AX5) cho 3 màn chính. Màn đang sửa chưa có trong script thì thêm một dòng vào `SCREENS` (và launch argument nếu cần).
- Mở từng ảnh bằng Read và nhìn thật. Ảnh trắng = chụp sớm, chụp lại.
- Màn push (chi tiết buổi, Thư viện, chi tiết động tác, menu lọc): mở bằng công cụ iOS Simulator (tap) trên chính máy SE đó. Thanh tab SE ở y≈636pt.
- Kiểm: không chữ bị cắt/tràn lề, không phần tử chồng nhau, chip/nút đủ 44pt, dark không mất tương phản, rỗng/lỗi hiện đúng (rỗng: tìm từ khoá vô nghĩa trong Thư viện; lỗi: chỉ xem được trong Preview).
- **So với màn cùng mẫu đã có** (A: Hồ sơ xuất phát `baseline.png`; B: Cài đặt `settings.png`): cùng lề 16pt, cùng kiểu thẻ/hàng, nút chính cùng vị trí.

**d. Báo cáo** — liệt kê: kết quả grep, `make check`, những ảnh đã xem (màn × light/dark/AX5), lỗi đã sửa, và cái gì **chưa** xem được (chỉ Preview hoặc chưa xem). Không nói "đã kiểm tra" nếu chỉ đọc code. Sửa mọi lệch trong một lượt rồi chạy lại 3c cho màn bị ảnh hưởng.

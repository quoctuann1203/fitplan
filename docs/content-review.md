# Duyệt nội dung động tác

25 động tác trong `content/exercises/` đều đang `"reviewed": false`, nên **chưa có động tác nào vào app**: `make content` hiện build 0 động tác. Duyệt xong động tác nào thì đổi `"reviewed": true` trong file đó, chạy `make content` và `make test`, rồi commit cả file JSON lẫn `Packages/FitKit/Sources/FitContent/Resources`.

Khi duyệt mỗi động tác, xem:
- **Đúng kỹ thuật và an toàn**: các bước, nhịp thở, lỗi hay gặp và cách sửa.
- **Văn phong** (design-system mục 6): ngắn, xưng "bạn", không dấu chấm than, giữ tên tiếng Anh của động tác.
- **Dễ hơn / khó hơn**: có hợp lý để đổi bài khi tập quá nặng hoặc quá nhẹ không.
- **Cách đếm**: đếm lần hay giữ giây, có tính riêng mỗi bên không.

## Danh sách

| Duyệt | # | Động tác | Dụng cụ | Đếm | Dễ hơn | Khó hơn |
| --- | --- | --- | --- | --- | --- | --- |
| [ ] | 1 | [Bodyweight Squat](../content/exercises/bodyweight-squat.json) | — | lần | — | goblet-squat |
| [ ] | 2 | [Goblet Squat](../content/exercises/goblet-squat.json) | tạ đơn | lần | bodyweight-squat | bulgarian-split-squat |
| [ ] | 3 | [Reverse Lunge](../content/exercises/reverse-lunge.json) | — | lần / bên | split-squat | bulgarian-split-squat |
| [ ] | 4 | [Split Squat](../content/exercises/split-squat.json) | — | lần / bên | bodyweight-squat | reverse-lunge |
| [ ] | 5 | [Bulgarian Split Squat](../content/exercises/bulgarian-split-squat.json) | ghế | lần / bên | reverse-lunge | — |
| [ ] | 6 | [Glute Bridge](../content/exercises/glute-bridge.json) | — | lần | — | single-leg-glute-bridge |
| [ ] | 7 | [Single-Leg Glute Bridge](../content/exercises/single-leg-glute-bridge.json) | — | lần / bên | glute-bridge | — |
| [ ] | 8 | [Dumbbell Romanian Deadlift](../content/exercises/dumbbell-romanian-deadlift.json) | tạ đơn | lần | glute-bridge | — |
| [ ] | 9 | [Calf Raise](../content/exercises/calf-raise.json) | — | lần | — | — |
| [ ] | 10 | [Knee Push-Up](../content/exercises/knee-push-up.json) | — | lần | incline-push-up | push-up |
| [ ] | 11 | [Incline Push-Up](../content/exercises/incline-push-up.json) | bàn | lần | — | knee-push-up |
| [ ] | 12 | [Push-Up](../content/exercises/push-up.json) | — | lần | knee-push-up | decline-push-up |
| [ ] | 13 | [Decline Push-Up](../content/exercises/decline-push-up.json) | ghế | lần | push-up | — |
| [ ] | 14 | [Pike Push-Up](../content/exercises/pike-push-up.json) | — | lần | dumbbell-shoulder-press | — |
| [ ] | 15 | [Dumbbell Floor Press](../content/exercises/dumbbell-floor-press.json) | tạ đơn | lần | — | — |
| [ ] | 16 | [Dumbbell Shoulder Press](../content/exercises/dumbbell-shoulder-press.json) | tạ đơn | lần | — | pike-push-up |
| [ ] | 17 | [One-Arm Dumbbell Row](../content/exercises/one-arm-dumbbell-row.json) | tạ đơn, ghế | lần / bên | band-row | inverted-table-row |
| [ ] | 18 | [Band Row](../content/exercises/band-row.json) | dây kháng lực | lần | band-pull-apart | one-arm-dumbbell-row |
| [ ] | 19 | [Band Pull-Apart](../content/exercises/band-pull-apart.json) | dây kháng lực | lần | — | band-row |
| [ ] | 20 | [Inverted Table Row](../content/exercises/inverted-table-row.json) | bàn | lần | one-arm-dumbbell-row | — |
| [ ] | 21 | [Plank](../content/exercises/plank.json) | — | giây | dead-bug | side-plank |
| [ ] | 22 | [Side Plank](../content/exercises/side-plank.json) | — | giây / bên | plank | — |
| [ ] | 23 | [Dead Bug](../content/exercises/dead-bug.json) | — | lần / bên | bird-dog | plank |
| [ ] | 24 | [Bird Dog](../content/exercises/bird-dog.json) | — | lần / bên | — | dead-bug |
| [ ] | 25 | [Mountain Climber](../content/exercises/mountain-climber.json) | — | giây | plank | — |

## Những chỗ tôi chưa chắc, cần bạn quyết

1. **Thứ tự chống đẩy**: Incline → Knee → Push-Up → Decline. Có tài liệu xếp Knee Push-Up dễ hơn Incline Push-Up. Thứ tự này dựa trên mặt bàn cao khoảng 75 cm; nếu bạn chống lên ghế thấp thì Incline sẽ khó hơn Knee.
2. **Pike Push-Up → dễ hơn là Dumbbell Shoulder Press**: không cùng kiểu dụng cụ, nhưng cùng chuyển động đẩy lên trên và chỉnh mức tạ được. Một lựa chọn khác là để trống.
3. **Bỏ trống "khó hơn"** ở Single-Leg Glute Bridge, Dumbbell Romanian Deadlift, Bulgarian Split Squat, Decline Push-Up, Side Plank, Mountain Climber, Inverted Table Row, và bỏ trống cả hai chiều ở Calf Raise, Dumbbell Floor Press: trong danh sách này không có bài nào khó hơn mà cùng chuyển động. Cách tăng độ khó lúc đó là thêm lần, thêm tạ hoặc chậm nhịp (ProgressionRules lo).
4. **Chuỗi bài bụng**: Bird Dog → Dead Bug → Plank → Side Plank. Mountain Climber có "dễ hơn" là Plank.
5. **Đếm theo giây**: Plank, Side Plank, Mountain Climber. Dead Bug, Bird Dog đếm lần **mỗi bên**.
6. **Inverted Table Row**: cần bàn rất chắc. Bài đã có lỗi "bàn không chắc" và cách kiểm, nhưng bạn có thể muốn bỏ bài này nếu bàn ở nhà không đủ chắc.
7. **Pike Push-Up**: cách sửa "đặt gối hoặc khăn gấp dưới đầu" để tránh đập đầu, xem có giữ không.
8. **Dumbbell Romanian Deadlift**: độ sâu gợi ý "khoảng giữa ống chân", tuỳ độ dẻo đùi sau.

## Ảnh minh hoạ

Mọi động tác dùng ảnh tạm cùng một kiểu: PNG 1200×900 (4:3), nền xám trung tính #E4E4E8, tên động tác + nhãn START/END + 1/2, 2/2. `ExerciseMedia` luân phiên 2 khung này. Ảnh thật thay vào `content/media/` **cùng tên file** (`<id>_start.png`, `<id>_end.png`, 4:3); validator báo lỗi nếu sai tỉ lệ. Tạo lại ảnh tạm: `make placeholders`.

Cần bạn xem: nền sáng này nằm trong khung `FitColor.fill` của `ExerciseMedia`, nên ở Dark Mode sẽ là một khối sáng. Ổn cho ảnh tạm, nhưng ảnh thật nên chọn nền hợp cả hai chế độ.

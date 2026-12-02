// Mẫu: C (Chi tiết) — push từ Cài đặt, title inline, FitScreen, BottomActionBar.
#if DEBUG
    import Foundation
    import SwiftUI

    /// DEBUG launch hook: `-designGallerySection <id>` opens Cài đặt › Design Gallery
    /// scrolled to that section, so screenshots can be scripted.
    public enum DesignGalleryLaunch {
        public static var section: String? {
            UserDefaults.standard.string(forKey: "designGallerySection")
        }
    }

    /// Every token and component in every state, for side-by-side consistency checks.
    /// DEBUG builds only.
    public struct DesignGallery: View {
        @State private var rpeEmpty: Int?
        @State private var rpeSelected: Int? = 7
        @State private var weight: Double? = 69
        @State private var waist: Double?
        @State private var neck: Double? = 3.7
        @State private var showsSheet = false
        @State private var runningEndsAt = Date.now.addingTimeInterval(75)
        @State private var tapCount = 0
        @State private var weekdaysFull: Set<Int> = [2, 4, 6]
        @State private var weekdaysPartial: Set<Int> = [3]

        private let initialSection: String?

        /// - Parameter initialSection: section id to scroll to on appear (e.g. "charts").
        ///   Defaults to the `-designGallerySection` launch argument, used for screenshots.
        public init(initialSection: String? = DesignGalleryLaunch.section) {
            self.initialSection = initialSection
        }

        /// Section ids, top to bottom.
        public static let sectionIDs = [
            "colors", "colors2", "type", "spacing", "format", "icons", "card", "metrics",
            "metrics2", "gauge",
            "buttons", "status", "timer", "timerDone", "workout", "workout2", "exerciseRow",
            "workoutRow", "dayCell", "stepList", "media",
            "media2", "field", "rpe", "steps", "states", "statesError", "comparison", "charts",
            "charts2",
        ]

        public var body: some View {
            ScrollViewReader { proxy in
                screen.task {
                    guard let initialSection else { return }
                    try? await Task.sleep(for: .milliseconds(500))
                    proxy.scrollTo(initialSection, anchor: .top)
                }
            }
        }

        private var screen: some View {
            FitScreen {
                tokens
                layout
                metrics
                buttons
                status
                timers
                workout
                input
                steps
                states
                results
            }
            .navigationTitle("Design Gallery")
            #if os(iOS)
                .navigationBarTitleDisplayMode(.inline)
            #endif
            .bottomActionBar(
                primary: FitAction("Mở sheet nhập liệu (mẫu D)") { showsSheet = true },
                secondary: FitAction("Khởi động lại hẹn giờ") {
                    runningEndsAt = .now.addingTimeInterval(75)
                }
            )
            .sheet(isPresented: $showsSheet) { MeasurementSheetDemo() }
        }

        // MARK: Tokens

        private func swatch(_ name: String, _ color: Color) -> some View {
            let shape = RoundedRectangle(cornerRadius: FitRadius.control, style: .continuous)
            return HStack(spacing: FitSpacing.m) {
                shape.fill(color)
                    .overlay { shape.strokeBorder(FitColor.separator) }
                    .frame(width: FitSize.minTapTarget, height: FitSize.minTapTarget)
                Text(name).font(FitFont.body.monospaced())
            }
        }

        @ViewBuilder private var tokens: some View {
            SectionHeader("Màu")
                .id("colors")
            FitCard {
                ForEach(Self.colors.prefix(7), id: \.0) { name, color in
                    swatch(name, color)
                }
            }
            FitCard {
                ForEach(Self.colors.dropFirst(7), id: \.0) { name, color in
                    swatch(name, color)
                }
            }
            .id("colors2")

            SectionHeader("Chữ")
                .id("type")
            FitCard {
                Text("sectionTitle").font(FitFont.sectionTitle)
                Text("cardTitle").font(FitFont.cardTitle)
                Text("body — Tập đều mỗi tuần").font(FitFont.body)
                Text("caption — ghi chú phụ").font(FitFont.caption)
                    .foregroundStyle(FitColor.textSecondary)
                HStack(alignment: .firstTextBaseline, spacing: FitSpacing.xs) {
                    Text("1:30").font(FitFont.metricHero)
                    Text("metricHero").font(FitFont.caption).foregroundStyle(FitColor.textSecondary)
                }
                HStack(alignment: .firstTextBaseline, spacing: FitSpacing.xs) {
                    Text("69,0").font(FitFont.metricValue)
                    Text("kg").font(FitFont.metricUnit).foregroundStyle(FitColor.textSecondary)
                }
            }

            SectionHeader("Khoảng cách và bo góc")
                .id("spacing")
            FitCard {
                ForEach(Self.spacings, id: \.0) { name, value in
                    HStack(spacing: FitSpacing.m) {
                        Text(name).font(FitFont.caption.monospaced())
                            .frame(minWidth: FitSpacing.xxl, alignment: .leading)
                        FitColor.accent.frame(width: value, height: FitSpacing.s)
                        Text(FitFormat.number(value, maxFractionDigits: 0))
                            .font(FitFont.caption)
                            .foregroundStyle(FitColor.textSecondary)
                    }
                }
                HStack(spacing: FitSpacing.m) {
                    RoundedRectangle(cornerRadius: FitRadius.card, style: .continuous)
                        .fill(FitColor.fill).frame(width: 64, height: 44)
                        .overlay { Text("card").font(FitFont.caption) }
                    RoundedRectangle(cornerRadius: FitRadius.control, style: .continuous)
                        .fill(FitColor.fill).frame(width: 64, height: 44)
                        .overlay { Text("control").font(FitFont.caption) }
                    Capsule().fill(FitColor.fill).frame(width: 64, height: 32)
                        .overlay { Text("chip").font(FitFont.caption) }
                }
            }

            SectionHeader("Định dạng (vi_VN)")
                .id("format")
            FitCard {
                ForEach(Self.formats, id: \.0) { name, value in
                    HStack {
                        Text(name).font(FitFont.caption.monospaced())
                            .foregroundStyle(FitColor.textSecondary)
                        Spacer()
                        Text(value).font(FitFont.body.monospacedDigit())
                    }
                }
            }

            SectionHeader("Icon")
                .id("icons")
            FitCard {
                LazyVGrid(
                    columns: [GridItem(.adaptive(minimum: 88), spacing: FitSpacing.s)],
                    alignment: .leading, spacing: FitSpacing.m
                ) {
                    ForEach(Self.icons, id: \.0) { name, symbol in
                        VStack(spacing: FitSpacing.xs) {
                            Image(systemName: symbol).font(FitFont.sectionTitle)
                                .foregroundStyle(FitColor.accent)
                            Text(name).font(FitFont.caption).foregroundStyle(FitColor.textSecondary)
                                .lineLimit(1).minimumScaleFactor(0.7)
                        }
                        .frame(maxWidth: .infinity)
                    }
                }
            }
        }

        // MARK: Components

        @ViewBuilder private var layout: some View {
            SectionHeader("FitCard · SectionHeader", actionTitle: "Xem tất cả") { tapCount += 1 }
                .id("card")
            FitCard {
                Text("FitCard").font(FitFont.cardTitle)
                Text("Nền surface, bo card 16, padding l. Đã bấm “Xem tất cả” \(tapCount) lần.")
                    .font(FitFont.body)
            }
        }

        @ViewBuilder private var metrics: some View {
            SectionHeader("MetricCard · MetricGrid")
                .id("metrics")
            Text(
                "Có dữ liệu: tốt (▼ xanh), xấu (▲ đỏ); không có dữ liệu: —; ghi chú thường / cảnh báo"
            )
            .font(FitFont.caption).foregroundStyle(FitColor.textSecondary)
            MetricGrid(MetricItem.samples)
            MetricGrid(Array(MetricItem.samples.prefix(3)))
                .id("metrics2")
            SectionHeader("MetricGauge")
                .id("gauge")
            MetricGauge(
                icon: FitIcon.bmi, label: "BMI", value: 24.4,
                valueText: FitFormat.number(24.4, fractionDigits: 1), range: 15...32,
                zones: GaugeZone.bmiAsianSample, rangeLabels: ("15", "32"),
                footnote: "Chuẩn châu Á")
            MetricGauge(
                icon: FitIcon.bmi, label: "BMI (bình thường)", value: 21,
                valueText: FitFormat.number(21, fractionDigits: 1), range: 15...32,
                zones: GaugeZone.bmiAsianSample, rangeLabels: ("15", "32"))
            MetricCard(
                MetricItem(
                    icon: FitIcon.weight, label: "Không đổi", value: FitFormat.weightValue(69),
                    unit: "kg",
                    change: .delta(0, unit: "kg", lowerIsBetter: true)))
        }

        @ViewBuilder private var buttons: some View {
            SectionHeader("PrimaryButton · SecondaryButton")
                .id("buttons")
            PrimaryButton("Bắt đầu buổi tập", systemImage: "play.fill") { tapCount += 1 }
            PrimaryButton("Đang lưu", isLoading: true) {}
            PrimaryButton("Lưu (bị tắt)") {}.disabled(true)
            SecondaryButton("Dời sang mai") { tapCount += 1 }
            SecondaryButton("Bỏ qua (bị tắt)") {}.disabled(true)
            Text("BottomActionBar: thanh đáy của màn này.")
                .font(FitFont.caption).foregroundStyle(FitColor.textSecondary)
        }

        @ViewBuilder private var status: some View {
            SectionHeader("FitChip · ProgressRing")
                .id("status")
            FitCard {
                ViewThatFits(in: .horizontal) {
                    HStack(spacing: FitSpacing.s) { chips }
                    VStack(alignment: .leading, spacing: FitSpacing.s) { chips }
                }
            }
            FitCard {
                ViewThatFits(in: .horizontal) {
                    HStack(spacing: FitSpacing.l) { rings }
                    VStack(spacing: FitSpacing.l) { rings }
                }
                .frame(maxWidth: .infinity)
            }
        }

        @ViewBuilder private var chips: some View {
            ForEach(FitChip.Kind.allCases, id: \.self) { FitChip($0) }
        }

        @ViewBuilder private var rings: some View {
            ProgressRing(
                progress: 0, value: "0/5", caption: "buổi", accessibilityLabel: "Buổi tập tuần này")
            ProgressRing(
                progress: 0.6, value: "3/5", caption: "buổi",
                accessibilityLabel: "Buổi tập tuần này")
            ProgressRing(progress: 1, value: "100%", accessibilityLabel: "Mục tiêu")
        }

        @ViewBuilder private var timers: some View {
            SectionHeader("CircularTimer")
                .id("timer")
            FitCard {
                Text("Đang chạy").font(FitFont.cardTitle)
                CircularTimer(endsAt: runningEndsAt, duration: 90).frame(maxWidth: .infinity)
            }
            FitCard {
                Text("Hết giờ").font(FitFont.cardTitle)
                CircularTimer(endsAt: .distantPast, duration: 90).frame(maxWidth: .infinity)
            }
            .id("timerDone")
            FitCard {
                Text("Động tác tính giờ, tạm dừng").font(FitFont.cardTitle)
                CircularTimer(
                    endsAt: .now, duration: 30, caption: "Đã tạm dừng",
                    systemImage: FitIcon.pause, accessibilityLabel: "Thời gian còn lại",
                    pausedRemaining: 18
                )
                .frame(maxWidth: .infinity)
            }
        }

        @ViewBuilder private var workout: some View {
            SectionHeader("WorkoutCard")
                .id("workout")
            WorkoutCard(title: "Toàn thân A", dateText: "T2, 8/12", minutes: 45, exerciseCount: 6)
            WorkoutCard(
                title: "Toàn thân B", dateText: "T4, 10/12", minutes: 40, exerciseCount: 5,
                status: .completed)
            WorkoutCard(title: "Toàn thân A", minutes: 30, exerciseCount: 6, status: .deload)
            WorkoutCard(
                title: "Kiểm tra thể lực", minutes: 15, exerciseCount: 3, status: .fitnessTest
            )
            .id("workout2")
            WorkoutCard(title: "Toàn thân B", minutes: 40, exerciseCount: 5, status: .missed)

            SectionHeader("ExerciseRow")
                .id("exerciseRow")
            FitCard {
                ExerciseRow(
                    name: "Squat", detail: FitFormat.setsReps(sets: 3, reps: 12),
                    thumbnail: Image(systemName: "figure.strengthtraining.functional"))
                Divider()
                ExerciseRow(
                    name: "Hít đất nghiêng (chưa có ảnh)",
                    detail: FitFormat.setsReps(sets: 3, reps: 10))
                Divider()
                ExerciseRow(
                    name: "Plank", detail: FitFormat.setsSeconds(sets: 3, seconds: 30),
                    thumbnail: Image(systemName: "figure.core.training"), showsChevron: false)
                Divider()
                ExerciseRow(
                    name: "Xoay khớp (icon)", detail: FitFormat.seconds(60),
                    systemImage: FitIcon.stretch)
            }

            FitCard {
                ExerciseRow(
                    name: "Squat (video)", detail: FitFormat.setsReps(sets: 3, reps: 12),
                    videoThumbnailURL: FitVideo.sampleSquat.thumbnailURL)
            }

            SectionHeader("WorkoutRow")
                .id("workoutRow")
            FitCard {
                WorkoutRow(
                    title: "Toàn thân A", dateText: "T2, 7/12", detail: "Gập gối, đẩy ngang, kéo",
                    chips: [.missed])
                Divider()
                WorkoutRow(
                    title: "Toàn thân C", dateText: "T6, 11/12",
                    detail: "Chân một bên, đẩy ngang, kéo", isToday: true)
                Divider()
                WorkoutRow(
                    title: "Kiểm tra thể lực", dateText: "T6, 1/1", chips: [.deload, .fitnessTest])
            }

            SectionHeader("DayCell")
                .id("dayCell")
            HStack(spacing: FitSpacing.xs) {
                DayCell(number: 8, status: .completed)
                DayCell(number: 9, status: .rest)
                DayCell(number: 10, status: .missed)
                DayCell(number: 11, status: .rest)
                DayCell(number: 12, status: .planned, isToday: true)
                DayCell(number: 13, status: .rest)
                DayCell(number: 28, status: .test)
            }

            SectionHeader("FitStepList")
                .id("stepList")
            FitCard {
                FitStepList([
                    "Chống hai tay rộng hơn vai một chút, duỗi thẳng chân.",
                    "Gập khuỷu tay, hạ ngực đến cách sàn khoảng một nắm tay.",
                    "Đẩy sàn ra xa để duỗi thẳng tay.",
                ])
            }

            SectionHeader("ExerciseVideoPlayer")
                .id("media")
            ExerciseVideoPlayer(video: .sampleSquat, title: "Squat")
            ExerciseVideoPlayer(video: nil, title: "Plank")
                .id("media2")
        }

        @ViewBuilder private var input: some View {
            SectionHeader("MeasurementField")
                .id("field")
            FitCard {
                MeasurementField(
                    "Cân nặng", value: $weight, unit: "kg", systemImage: FitIcon.weight)
                Divider()
                MeasurementField(
                    "Vòng eo (trống)", value: $waist, unit: "cm", systemImage: FitIcon.waist)
                Divider()
                MeasurementField(
                    "Vòng cổ", value: $neck, unit: "cm",
                    errorMessage: "Vòng cổ phải từ 25 đến 60 cm")
            }

            SectionHeader("RPEPicker")
                .id("rpe")
            FitCard { RPEPicker(selection: $rpeEmpty) }
            FitCard { RPEPicker(selection: $rpeSelected) }
        }

        @ViewBuilder private var steps: some View {
            SectionHeader("StepProgressBar · WeekdayPicker")
                .id("steps")
            FitCard {
                StepProgressBar(current: 1, total: 4)
                StepProgressBar(current: 3, total: 4)
            }
            FitCard { WeekdayPicker(selection: $weekdaysFull, maxCount: 3) }
            FitCard { WeekdayPicker(selection: $weekdaysPartial, maxCount: 5) }
        }

        @ViewBuilder private var states: some View {
            SectionHeader("FitEmptyState · FitErrorState")
                .id("states")
            FitCard {
                FitEmptyState(
                    "Chưa có số đo", systemImage: FitIcon.waist,
                    message: "Đo cân nặng và vòng eo để bắt đầu theo dõi.", actionTitle: "Đo ngay"
                ) { tapCount += 1 }
            }
            FitCard {
                FitEmptyState(
                    "Hôm nay nghỉ", systemImage: FitIcon.rest, message: "Không có buổi tập nào.")
            }
            FitCard { FitErrorState { tapCount += 1 } }
                .id("statesError")
        }

        @ViewBuilder private var results: some View {
            SectionHeader("ComparisonRow")
                .id("comparison")
            FitCard {
                ComparisonRow(
                    "Cân nặng", systemImage: FitIcon.weight, before: FitFormat.weight(69),
                    after: FitFormat.weight(66.5),
                    change: .delta(-2.5, unit: "kg", lowerIsBetter: true))
                Divider()
                ComparisonRow(
                    "Vòng eo", systemImage: FitIcon.waist, before: FitFormat.length(84),
                    after: FitFormat.length(85), change: .delta(1, unit: "cm", lowerIsBetter: true))
                Divider()
                ComparisonRow(
                    "% mỡ", systemImage: FitIcon.bodyFat, before: FitFormat.percent(18.1),
                    after: "—",
                    change: nil)
            }

            SectionHeader("FitChartCard")
                .id("charts")
            FitChartCard(
                "Vòng eo", subtitle: "4 tuần gần nhất",
                series: [.sample(.waist, [84, 83.5, 82.5, 82])], unit: "cm",
                summary: "Vòng eo giảm 2 cm sau 4 tuần")
            FitChartCard(
                "Cân nặng", subtitle: "Xấu đi", series: [.sample(.weight, [69, 69.4, 69.8, 70.1])],
                unit: "kg", summary: "Cân nặng tăng 1,1 kg sau 4 tuần")
            FitChartCard(
                "Vòng eo (cm) và cân nặng (kg)", subtitle: "Nhiều đường: có chú thích",
                series: [
                    .sample(.waist, [84, 83.5, 82.5, 82]),
                    .sample(.weight, [69, 68.6, 68.4, 68]),
                ],
                unit: "", summary: "Vòng eo giảm 2 cm, cân nặng giảm 1 kg sau 4 tuần"
            )
            .id("charts2")
            FitChartCard(
                "Vòng eo", subtitle: "Chưa có dữ liệu", series: [ChartSeries(.waist, points: [])],
                unit: "cm", summary: "")
        }

        // MARK: Data

        private static let colors: [(String, Color)] = [
            ("accent", FitColor.accent), ("onAccent", FitColor.onAccent),
            ("background", FitColor.background), ("surface", FitColor.surface),
            ("textPrimary", FitColor.textPrimary), ("textSecondary", FitColor.textSecondary),
            ("separator", FitColor.separator), ("fill", FitColor.fill),
            ("positive", FitColor.positive), ("warning", FitColor.warning),
            ("negative", FitColor.negative), ("chartWaist", FitColor.chartWaist),
            ("chartWeight", FitColor.chartWeight), ("chartBodyFat", FitColor.chartBodyFat),
        ]

        private static let spacings: [(String, CGFloat)] = [
            ("xs", FitSpacing.xs), ("s", FitSpacing.s), ("m", FitSpacing.m), ("l", FitSpacing.l),
            ("xl", FitSpacing.xl), ("xxl", FitSpacing.xxl),
        ]

        private static let formats: [(String, String)] = [
            ("weight", FitFormat.weight(69)), ("length", FitFormat.length(84)),
            ("percent", FitFormat.percent(18.1)), ("kcal", FitFormat.kcal(1920)),
            ("kcal range", FitFormat.kcal(1720...1920)), ("grams", FitFormat.grams(110...138)),
            ("change", FitFormat.change(-0.5, unit: "kg")), ("day", FitFormat.day(.now)),
            ("time", FitFormat.time(.now)), ("timer", FitFormat.timer(90)),
            ("setsReps", FitFormat.setsReps(sets: 3, reps: 12)),
        ]

        private static let icons: [(String, String)] = [
            ("today", FitIcon.today), ("schedule", FitIcon.schedule),
            ("progress", FitIcon.progress),
            ("settings", FitIcon.settings), ("weight", FitIcon.weight), ("waist", FitIcon.waist),
            ("bodyFat", FitIcon.bodyFat), ("duration", FitIcon.duration), ("bmi", FitIcon.bmi),
            ("energy", FitIcon.energy), ("protein", FitIcon.protein), ("goal", FitIcon.goal),
            ("health", FitIcon.health), ("info", FitIcon.info),
            ("completed", FitIcon.completed), ("missed", FitIcon.missed),
            ("deload", FitIcon.deload),
            ("fitnessTest", FitIcon.fitnessTest), ("rest", FitIcon.rest),
            ("progressPhoto", FitIcon.progressPhoto), ("exercise", FitIcon.exercise),
            ("placeholder", FitIcon.exercisePlaceholder), ("chevron", FitIcon.chevron),
            ("close", FitIcon.close), ("back", FitIcon.back), ("increase", FitIcon.increase),
            ("decrease", FitIcon.decrease),
            ("unchanged", FitIcon.unchanged), ("error", FitIcon.error),
            ("designGallery", FitIcon.designGallery),
            ("library", FitIcon.library), ("filter", FitIcon.filter),
            ("filterActive", FitIcon.filterActive), ("walk", FitIcon.walk),
            ("stretch", FitIcon.stretch), ("breathing", FitIcon.breathing),
            ("mistake", FitIcon.mistake), ("fix", FitIcon.fix), ("easier", FitIcon.easier),
            ("harder", FitIcon.harder), ("equipment", FitIcon.equipment),
        ]
    }

    /// Mẫu D demo: sheet, NavigationStack, Huỷ trái / Lưu phải, Form insetGrouped.
    private struct MeasurementSheetDemo: View {
        @Environment(\.dismiss) private var dismiss
        @State private var weight: Double? = 69
        @State private var waist: Double? = 84
        @State private var neck: Double?

        var body: some View {
            NavigationStack {
                Form {
                    Section {
                        MeasurementField(
                            "Cân nặng", value: $weight, unit: "kg", systemImage: FitIcon.weight)
                        MeasurementField(
                            "Vòng eo", value: $waist, unit: "cm", systemImage: FitIcon.waist)
                        MeasurementField("Vòng cổ", value: $neck, unit: "cm")
                    } footer: {
                        Text("Đo buổi sáng, trước khi ăn.")
                    }
                }
                .navigationTitle("Check-in tuần")
                #if os(iOS)
                    .navigationBarTitleDisplayMode(.inline)
                #endif
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) { Button("Huỷ") { dismiss() } }
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Lưu") { dismiss() }.disabled(neck == nil)
                    }
                }
            }
        }
    }

    #Preview("Sheet mẫu D") { MeasurementSheetDemo() }
    #Preview("Sheet mẫu D · Dark") { MeasurementSheetDemo().preferredColorScheme(.dark) }
    #Preview("Sheet mẫu D · A11y 3") {
        MeasurementSheetDemo().dynamicTypeSize(.accessibility3)
    }

    private struct DesignGallerySample: View {
        var body: some View {
            NavigationStack { DesignGallery() }
        }
    }

    #Preview("Light") { DesignGallerySample() }
    #Preview("Dark") { DesignGallerySample().preferredColorScheme(.dark) }
    #Preview("A11y 3") { DesignGallerySample().dynamicTypeSize(.accessibility3) }
#endif

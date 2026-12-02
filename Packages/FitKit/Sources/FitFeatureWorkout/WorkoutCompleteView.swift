// Mẫu: E (Toàn màn hình tập trung) — màn hoàn thành, cuối Workout Player (cùng fullScreenCover).
// Thứ tự: icon + "Hoàn thành" + tên buổi → MetricGrid (thời gian, động tác, kcal ước tính)
// → buổi kiểm tra: thẻ "Kết quả kiểm tra" (mở sheet D) → "Sau buổi tập nên ăn gì" (đạm, tinh bột,
// nước, gợi ý món, mục tiêu cả ngày). Nút chính "Xong" (buổi kiểm tra chưa ghi: "Ghi kết quả",
// phụ "Bỏ qua, không ghi").
import FitCore
import FitDesign
import SwiftUI

struct WorkoutCompleteView: View {
    let session: PlayerSession
    let activeSeconds: TimeInterval
    let exerciseCount: Int
    /// Plank hold timed by the player, to prefill the test results.
    let measuredPlankSeconds: Int?
    let saveFailed: Bool
    @Binding var testResult: TestResultInput?
    let onDone: () -> Void

    @State private var appeared = false
    @State private var editsResult = false
    @ScaledMetric(relativeTo: .body) private var iconWidth = FitSize.iconColumn
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        FitScreen {
            header
            if saveFailed {
                FitCard {
                    Label {
                        Text(
                            "Không lưu được buổi tập. Bấm Xong để thử lại."
                        )
                        .font(FitFont.body)
                    } icon: {
                        Image(systemName: FitIcon.error).foregroundStyle(FitColor.warning)
                    }
                }
            }
            MetricGrid(metrics)
            if session.isTest { testCard }
            if let nutrition {
                SectionHeader("Sau buổi tập nên ăn gì")
                nutritionCard(nutrition)
            }
        }
        .navigationTitle("Hoàn thành")
        #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar(.hidden, for: .navigationBar)
        #endif
        .modifier(
            DoneBar(
                needsResult: session.isTest && testResult == nil,
                record: {
                    editsResult = true
                }, done: onDone)
        )
        .sheet(isPresented: $editsResult) {
            TestResultSheet(initial: testResult, plankSeconds: measuredPlankSeconds) {
                testResult = $0
            }
        }
        .onAppear { appeared = true }
    }

    private var header: some View {
        VStack(spacing: FitSpacing.s) {
            Image(systemName: FitIcon.completed)
                .font(FitFont.heroIcon)
                .foregroundStyle(FitColor.positive)
                .symbolEffect(.bounce, value: appeared && !reduceMotion)
                .accessibilityHidden(true)
            Text("Hoàn thành")
                .font(FitFont.heroTitle)
                .foregroundStyle(FitColor.textPrimary)
            Text(session.title)
                .font(FitFont.body)
                .foregroundStyle(FitColor.textSecondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.top, FitSpacing.xl)
        .accessibilityElement(children: .combine)
    }

    private var metrics: [MetricItem] {
        let minutes = activeSeconds / 60
        let kcal = session.weightKg.flatMap {
            try? BodyFormulas.activeKcal(
                met: BodyFormulas.homeWorkoutMET, weightKg: $0, minutes: minutes)
        }
        return [
            MetricItem(
                icon: FitIcon.duration, label: "Thời gian",
                value: FitFormat.durationValue(activeSeconds),
                unit: FitFormat.durationUnit(activeSeconds)),
            MetricItem(
                icon: FitIcon.exercise, label: "Động tác",
                value: FitFormat.integer(exerciseCount)),
            MetricItem(
                icon: FitIcon.energy, label: "Năng lượng", value: kcal.map(FitFormat.kcalValue),
                unit: "kcal", note: MetricNote("Ước tính")),
        ]
    }

    // MARK: Test results

    @ViewBuilder private var testCard: some View {
        SectionHeader("Kết quả kiểm tra")
        FitCard {
            if let result = testResult {
                row(FitIcon.fitnessTest, "Push-Up", FitFormat.times(result.pushUps))
                row(FitIcon.fitnessTest, "Squat 60 giây", FitFormat.times(result.squatsIn60s))
                row(FitIcon.fitnessTest, "Plank", FitFormat.seconds(result.plankSeconds))
                if let rows = result.tableRows {
                    row(FitIcon.fitnessTest, "Table Row", FitFormat.times(rows))
                }
                if let body = result.body {
                    row(FitIcon.weight, "Cân nặng", FitFormat.weight(body.weightKg))
                    row(FitIcon.waist, "Vòng eo", FitFormat.length(body.waistCm))
                }
                Button("Sửa kết quả", systemImage: FitIcon.record) { editsResult = true }
                    .font(FitFont.body)
                    .frame(minHeight: FitSize.minTapTarget)
            } else {
                Text("Ghi số lần, số giây bạn làm được để so với lần kiểm tra sau.")
                    .font(FitFont.body)
                    .foregroundStyle(FitColor.textSecondary)
            }
        }
    }

    private var nutrition: PostWorkoutNutrition? {
        session.weightKg.flatMap {
            try? PostWorkoutNutrition(kind: session.nutrition, weightKg: $0)
        }
    }

    private func nutritionCard(_ nutrition: PostWorkoutNutrition) -> some View {
        FitCard {
            Text(
                "Ăn một bữa trong \(PostWorkoutNutrition.withinHours)\(FitFormat.unitSpace)giờ sau tập"
            )
            .font(FitFont.cardTitle)
            row(FitIcon.protein, "Đạm", FitFormat.grams(nutrition.proteinGrams))
            row(FitIcon.carbs, "Tinh bột", FitFormat.grams(nutrition.carbGrams))
            row(FitIcon.water, "Nước", FitFormat.milliliters(PostWorkoutNutrition.waterMl))
            Divider()
            Text("Gợi ý món").font(FitFont.cardTitle)
            ForEach(nutrition.mealIdeas, id: \.self) { idea in
                Label {
                    Text(idea).font(FitFont.body)
                } icon: {
                    Image(systemName: FitIcon.fix)
                        .foregroundStyle(FitColor.accent)
                        .frame(width: iconWidth)
                }
            }
            if let calories = session.dailyCalories, let protein = session.dailyProtein {
                Divider()
                Text(
                    "Cả ngày: \(FitFormat.kcal(calories)), đạm \(FitFormat.grams(protein))."
                )
                .font(FitFont.caption)
                .foregroundStyle(FitColor.textSecondary)
            }
        }
    }

    private func row(_ icon: String, _ label: String, _ value: String) -> some View {
        HStack {
            Label {
                Text(label).font(FitFont.body)
            } icon: {
                Image(systemName: icon)
                    .foregroundStyle(FitColor.accent)
                    .frame(width: iconWidth)
            }
            Spacer(minLength: FitSpacing.s)
            Text(value)
                .font(FitFont.body.monospacedDigit())
                .foregroundStyle(FitColor.textPrimary)
        }
        .accessibilityElement(children: .combine)
    }
}

/// "Xong", or for a test session without results: "Ghi kết quả" + "Bỏ qua, không ghi".
private struct DoneBar: ViewModifier {
    let needsResult: Bool
    let record: () -> Void
    let done: () -> Void

    func body(content: Content) -> some View {
        if needsResult {
            content.bottomActionBar(
                primary: FitAction("Ghi kết quả", systemImage: FitIcon.record, handler: record),
                secondary: FitAction("Bỏ qua, không ghi", handler: done))
        } else {
            content.bottomActionBar(primary: FitAction("Xong", handler: done))
        }
    }
}

// Mẫu: D (Nhập liệu, sheet) — ghi kết quả buổi kiểm tra thể lực, mở từ màn hoàn thành.
// Nhóm 1: 4 bài kiểm tra (plank điền sẵn từ đồng hồ trong lúc tập). Nhóm 2: số đo cơ thể (tuỳ chọn,
// phải đủ cả 3 nếu nhập). Huỷ trái / Lưu phải. Chưa ghi vào máy: lưu cùng lúc với "Xong".
import FitCore
import FitDesign
import SwiftUI

/// What the person typed after a fitness test. Saved together with the session.
struct TestResultInput: Equatable {
    var pushUps: Int
    var squatsIn60s: Int
    var plankSeconds: Int
    var tableRows: Int?
    /// All three or none.
    var body: (weightKg: Double, waistCm: Double, neckCm: Double)?

    static func == (a: Self, b: Self) -> Bool {
        a.pushUps == b.pushUps && a.squatsIn60s == b.squatsIn60s
            && a.plankSeconds == b.plankSeconds && a.tableRows == b.tableRows
            && a.body?.weightKg == b.body?.weightKg && a.body?.waistCm == b.body?.waistCm
            && a.body?.neckCm == b.body?.neckCm
    }
}

struct TestResultSheet: View {
    let onSave: (TestResultInput) -> Void

    @State private var pushUps: Double?
    @State private var squats: Double?
    @State private var plank: Double?
    @State private var rows: Double?
    @State private var weight: Double?
    @State private var waist: Double?
    @State private var neck: Double?
    @Environment(\.dismiss) private var dismiss

    /// - Parameters:
    ///   - initial: an earlier entry to edit.
    ///   - plankSeconds: measured by the player's stopwatch, used when there is no entry yet.
    init(
        initial: TestResultInput?, plankSeconds: Int?,
        onSave: @escaping (TestResultInput) -> Void
    ) {
        self.onSave = onSave
        _pushUps = State(initialValue: initial.map { Double($0.pushUps) })
        _squats = State(initialValue: initial.map { Double($0.squatsIn60s) })
        _plank = State(
            initialValue: (initial?.plankSeconds ?? plankSeconds).map(Double.init))
        _rows = State(initialValue: initial?.tableRows.map(Double.init))
        _weight = State(initialValue: initial?.body?.weightKg)
        _waist = State(initialValue: initial?.body?.waistCm)
        _neck = State(initialValue: initial?.body?.neckCm)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    count("Push-Up tối đa", $pushUps, unit: "lần", error: wholeError(pushUps))
                    count("Squat trong 60 giây", $squats, unit: "lần", error: wholeError(squats))
                    count("Plank lâu nhất", $plank, unit: "giây", error: wholeError(plank))
                    count(
                        "Inverted Table Row tối đa", $rows, unit: "lần", error: wholeError(rows))
                } header: {
                    Text("Kết quả")
                } footer: {
                    Text(
                        "Plank đã điền theo đồng hồ lúc tập. Bỏ trống Table Row nếu bạn không làm.")
                }
                Section {
                    MeasurementField(
                        "Cân nặng", value: $weight, unit: "kg", systemImage: FitIcon.weight)
                    MeasurementField(
                        "Vòng eo", value: $waist, unit: "cm", systemImage: FitIcon.waist)
                    MeasurementField(
                        "Vòng cổ", value: $neck, unit: "cm", systemImage: FitIcon.waist,
                        errorMessage: bodyIssue)
                } header: {
                    Text("Số đo cơ thể")
                } footer: {
                    Text("Tuỳ chọn. Đo buổi sáng, trước khi ăn, cùng cách đo với lần đầu.")
                }
            }
            #if os(iOS)
                .listStyle(.insetGrouped)
                .navigationBarTitleDisplayMode(.inline)
            #endif
            .navigationTitle("Kết quả kiểm tra")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Huỷ") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Lưu") {
                        if let input {
                            onSave(input)
                            dismiss()
                        }
                    }
                    .disabled(input == nil)
                }
            }
        }
    }

    private func count(
        _ label: String, _ value: Binding<Double?>, unit: String, error: String?
    ) -> some View {
        MeasurementField(label, value: value, unit: unit, fractionDigits: 0, errorMessage: error)
    }

    private func wholeError(_ value: Double?) -> String? {
        guard let value else { return nil }
        return value >= 0 && value == value.rounded() ? nil : "Nhập số nguyên từ 0."
    }

    private var bodyIssue: String? {
        let filled = [weight, waist, neck].compactMap { $0 }.count
        if filled == 1 || filled == 2 {
            return "Nhập đủ cân nặng, vòng eo và vòng cổ, hoặc bỏ trống cả ba."
        }
        if let neck, let waist, neck >= waist { return "Vòng cổ phải nhỏ hơn vòng eo." }
        return nil
    }

    /// Nil until the three required results are valid and the body section is all-or-none.
    private var input: TestResultInput? {
        guard let pushUps, let squats, let plank,
            [pushUps, squats, plank].allSatisfy({ wholeError($0) == nil }),
            wholeError(rows) == nil, bodyIssue == nil
        else { return nil }
        let body: (Double, Double, Double)? =
            if let weight, let waist, let neck { (weight, waist, neck) } else { nil }
        return TestResultInput(
            pushUps: Int(pushUps), squatsIn60s: Int(squats), plankSeconds: Int(plank),
            tableRows: rows.map { Int($0) },
            body: body.map { (weightKg: $0.0, waistCm: $0.1, neckCm: $0.2) })
    }
}

#if DEBUG
    #Preview("Light") {
        TestResultSheet(initial: nil, plankSeconds: 48) { _ in }
    }
    #Preview("Dark") {
        TestResultSheet(initial: nil, plankSeconds: 48) { _ in }.preferredColorScheme(.dark)
    }
    #Preview("A11y 3") {
        TestResultSheet(initial: nil, plankSeconds: 48) { _ in }
            .dynamicTypeSize(.accessibility3)
    }
#endif

// Mẫu: component — ô nhập số trong mẫu D (sheet nhập liệu, Form insetGrouped).
import SwiftUI

/// Numeric input with a unit, decimal keypad and a "Xong" key above the keyboard.
/// Accepts both "84,5" and "84.5". An empty field gives `nil`.
public struct MeasurementField: View {
    private let label: String
    private let systemImage: String?
    private let unit: String
    private let fractionDigits: Int
    private let errorMessage: String?
    @Binding private var value: Double?
    @State private var text = ""
    @FocusState private var isFocused: Bool
    @Environment(\.dynamicTypeSize) private var typeSize

    /// - Parameter errorMessage: shown under the field in `negative` when non-nil.
    public init(
        _ label: String, value: Binding<Double?>, unit: String, systemImage: String? = nil,
        fractionDigits: Int = 1, errorMessage: String? = nil
    ) {
        self.label = label
        self._value = value
        self.unit = unit
        self.systemImage = systemImage
        self.fractionDigits = fractionDigits
        self.errorMessage = errorMessage
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: FitSpacing.xs) {
            let layout =
                typeSize.isAccessibilitySize
                ? AnyLayout(VStackLayout(alignment: .leading, spacing: FitSpacing.xs))
                : AnyLayout(HStackLayout(spacing: FitSpacing.s))
            layout {
                labelView
                if !typeSize.isAccessibilitySize { Spacer(minLength: FitSpacing.s) }
                HStack(alignment: .firstTextBaseline, spacing: FitSpacing.xs) {
                    TextField("0", text: $text)
                        .font(FitFont.body.monospacedDigit())
                        .multilineTextAlignment(typeSize.isAccessibilitySize ? .leading : .trailing)
                        .focused($isFocused)
                        #if os(iOS)
                            .keyboardType(.decimalPad)
                        #endif
                        .accessibilityLabel("\(label), \(unit)")
                    Text(unit)
                        .font(FitFont.metricUnit)
                        .foregroundStyle(FitColor.textSecondary)
                        .accessibilityHidden(true)
                }
                .frame(minHeight: FitSize.minTapTarget)
            }
            if let errorMessage {
                Label(errorMessage, systemImage: FitIcon.error)
                    .font(FitFont.caption)
                    .foregroundStyle(FitColor.negative)
            }
        }
        .onAppear { text = Self.format(value, fractionDigits) }
        .onChange(of: text) { _, newText in
            let parsed = Self.parse(newText)
            if parsed != value { value = parsed }
        }
        .onChange(of: value) { _, newValue in
            if Self.parse(text) != newValue { text = Self.format(newValue, fractionDigits) }
        }
        #if os(iOS)
            .toolbar {
                if isFocused {
                    ToolbarItemGroup(placement: .keyboard) {
                        Spacer()
                        Button("Xong") { isFocused = false }
                        .font(FitFont.button)
                    }
                }
            }
        #endif
    }

    @ViewBuilder private var labelView: some View {
        if let systemImage {
            Label(label, systemImage: systemImage)
                .font(FitFont.body)
                .foregroundStyle(FitColor.textPrimary)
        } else {
            Text(label)
                .font(FitFont.body)
                .foregroundStyle(FitColor.textPrimary)
        }
    }

    static func parse(_ text: String) -> Double? {
        let normalized = text.trimmingCharacters(in: .whitespaces)
            .replacingOccurrences(of: ",", with: ".")
        return normalized.isEmpty ? nil : Double(normalized)
    }

    static func format(_ value: Double?, _ fractionDigits: Int) -> String {
        guard let value else { return "" }
        return value.formatted(
            .number.precision(.fractionLength(0...fractionDigits)).grouping(.never)
                .locale(FitFormat.locale))
    }
}

private struct MeasurementFieldSample: View {
    @State private var weight: Double? = 69
    @State private var waist: Double? = nil
    @State private var neck: Double? = 3.7

    var body: some View {
        NavigationStack {
            Form {
                Section("Số đo tuần này") {
                    MeasurementField(
                        "Cân nặng", value: $weight, unit: "kg", systemImage: FitIcon.weight)
                    MeasurementField(
                        "Vòng eo", value: $waist, unit: "cm", systemImage: FitIcon.waist)
                    MeasurementField(
                        "Vòng cổ", value: $neck, unit: "cm",
                        errorMessage: "Vòng cổ phải từ 25 đến 60 cm")
                }
            }
            .navigationTitle("Check-in tuần")
        }
    }
}

#Preview("Light") { MeasurementFieldSample() }
#Preview("Dark") { MeasurementFieldSample().preferredColorScheme(.dark) }
#Preview("A11y 3") { MeasurementFieldSample().dynamicTypeSize(.accessibility3) }

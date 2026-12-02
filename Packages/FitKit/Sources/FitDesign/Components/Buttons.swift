// Mẫu: component — nút chính/phụ, đặt trong BottomActionBar (mẫu C, E) hoặc thẻ.
import SwiftUI

/// Full-width primary action: accent fill, `onAccent` label, at least 50 pt tall.
public struct PrimaryButton: View {
    private let title: String
    private let systemImage: String?
    private let isLoading: Bool
    private let action: () -> Void

    public init(
        _ title: String, systemImage: String? = nil, isLoading: Bool = false,
        action: @escaping () -> Void
    ) {
        self.title = title
        self.systemImage = systemImage
        self.isLoading = isLoading
        self.action = action
    }

    public var body: some View {
        Button(action: action) {
            ButtonLabel(title: title, systemImage: systemImage, isLoading: isLoading)
        }
        .buttonStyle(FitButtonStyle(kind: .primary))
        // Loading keeps the accent fill (it is busy, not unavailable) but ignores taps.
        .allowsHitTesting(!isLoading)
        .accessibilityValue(isLoading ? "Đang xử lý" : "")
    }
}

/// Same size as `PrimaryButton`; accent outline and text.
public struct SecondaryButton: View {
    private let title: String
    private let systemImage: String?
    private let action: () -> Void

    public init(_ title: String, systemImage: String? = nil, action: @escaping () -> Void) {
        self.title = title
        self.systemImage = systemImage
        self.action = action
    }

    public var body: some View {
        Button(action: action) {
            ButtonLabel(title: title, systemImage: systemImage, isLoading: false)
        }
        .buttonStyle(FitButtonStyle(kind: .secondary))
    }
}

private struct ButtonLabel: View {
    let title: String
    let systemImage: String?
    let isLoading: Bool

    var body: some View {
        HStack(spacing: FitSpacing.s) {
            if isLoading {
                ProgressView().tint(FitColor.onAccent)
            } else if let systemImage {
                Image(systemName: systemImage)
            }
            Text(title).multilineTextAlignment(.center)
        }
    }
}

private struct FitButtonStyle: ButtonStyle {
    enum Kind { case primary, secondary }
    let kind: Kind
    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func makeBody(configuration: Configuration) -> some View {
        let shape = RoundedRectangle(cornerRadius: FitRadius.control, style: .continuous)
        configuration.label
            .font(FitFont.button)
            .foregroundStyle(foreground)
            .padding(.horizontal, FitSpacing.l)
            .padding(.vertical, FitSpacing.m)
            .frame(maxWidth: .infinity, minHeight: FitSize.buttonHeight)
            .background(background, in: shape)
            .overlay {
                if kind == .secondary {
                    shape.strokeBorder(
                        isEnabled ? FitColor.accent : FitColor.separator, lineWidth: 1.5)
                }
            }
            .contentShape(shape)
            // A small press-in reads as "pushed" without the flash of a big opacity drop.
            .scaleEffect(configuration.isPressed && !reduceMotion ? 0.97 : 1)
            .opacity(configuration.isPressed ? 0.85 : 1)
            .animation(.snappy(duration: 0.2), value: configuration.isPressed)
            .animation(.easeInOut(duration: 0.2), value: isEnabled)
    }

    private var foreground: Color {
        guard isEnabled else { return FitColor.textSecondary }
        return kind == .primary ? FitColor.onAccent : FitColor.accent
    }

    private var background: Color {
        switch kind {
        case .primary: isEnabled ? FitColor.accent : FitColor.fill
        case .secondary: .clear
        }
    }
}

private struct ButtonsSample: View {
    var body: some View {
        FitScreen {
            PrimaryButton("Bắt đầu buổi tập", systemImage: "play.fill") {}
            PrimaryButton("Đang lưu", isLoading: true) {}
            PrimaryButton("Lưu") {}.disabled(true)
            SecondaryButton("Dời sang mai") {}
            SecondaryButton("Bỏ qua") {}.disabled(true)
        }
    }
}

#Preview("Light") { ButtonsSample() }
#Preview("Dark") { ButtonsSample().preferredColorScheme(.dark) }
#Preview("A11y 3") { ButtonsSample().dynamicTypeSize(.accessibility3) }

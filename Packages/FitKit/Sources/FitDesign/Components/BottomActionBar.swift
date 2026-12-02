// Mẫu: component — thanh hành động đáy cho mẫu C và E.
import SwiftUI

/// One action for `BottomActionBar`.
public struct FitAction {
    public var title: String
    public var systemImage: String?
    public var isEnabled: Bool
    public var handler: () -> Void

    public init(
        _ title: String, systemImage: String? = nil, isEnabled: Bool = true,
        handler: @escaping () -> Void
    ) {
        self.title = title
        self.systemImage = systemImage
        self.isEnabled = isEnabled
        self.handler = handler
    }
}

/// Bottom bar holding one primary action and at most one secondary action.
/// Attach with `.bottomActionBar(primary:secondary:)` so it sits in the bottom safe area.
public struct BottomActionBar: View {
    private let primary: FitAction
    private let secondary: FitAction?

    public init(primary: FitAction, secondary: FitAction? = nil) {
        self.primary = primary
        self.secondary = secondary
    }

    public var body: some View {
        VStack(spacing: FitSpacing.s) {
            PrimaryButton(primary.title, systemImage: primary.systemImage, action: primary.handler)
                .disabled(!primary.isEnabled)
            if let secondary {
                SecondaryButton(
                    secondary.title, systemImage: secondary.systemImage, action: secondary.handler
                )
                .disabled(!secondary.isEnabled)
            }
        }
        .padding(.horizontal, FitSpacing.l)
        .padding(.vertical, FitSpacing.m)
        .frame(maxWidth: .infinity)
        // The bar is pinned, so at the largest sizes it would cover most of a small screen.
        // Cap it at AX1; the content above still scales fully.
        .dynamicTypeSize(...DynamicTypeSize.accessibility1)
        .background(.bar)
        .overlay(alignment: .top) {
            FitColor.separator.frame(height: 0.5)
        }
    }
}

extension View {
    /// Pins a `BottomActionBar` to the bottom safe area of this view.
    public func bottomActionBar(primary: FitAction, secondary: FitAction? = nil) -> some View {
        safeAreaInset(edge: .bottom, spacing: 0) {
            BottomActionBar(primary: primary, secondary: secondary)
        }
    }
}

private struct BottomActionBarSample: View {
    var body: some View {
        NavigationStack {
            FitScreen {
                ForEach(0..<6) { index in
                    FitCard { Text("Bài \(index + 1)").font(FitFont.body) }
                }
            }
            .navigationTitle("Chi tiết buổi")
            #if os(iOS)
                .navigationBarTitleDisplayMode(.inline)
            #endif
            .bottomActionBar(
                primary: FitAction("Bắt đầu", systemImage: "play.fill") {},
                secondary: FitAction("Dời sang mai") {})
        }
    }
}

#Preview("Light") { BottomActionBarSample() }
#Preview("Dark") { BottomActionBarSample().preferredColorScheme(.dark) }
#Preview("A11y 3") { BottomActionBarSample().dynamicTypeSize(.accessibility3) }

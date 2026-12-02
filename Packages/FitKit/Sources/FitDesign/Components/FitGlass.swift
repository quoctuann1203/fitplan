// Mẫu: component — nền "kính" cho nút nổi trên ảnh/video (mẫu C, E).
import SwiftUI

extension View {
    /// Liquid Glass on iOS 26+, `ultraThinMaterial` on iOS 17–18.
    /// Only for small controls floating over media; cards stay on `surface`.
    public func fitGlass<S: Shape>(in shape: S, interactive: Bool = false) -> some View {
        modifier(FitGlassModifier(shape: shape, interactive: interactive))
    }
}

private struct FitGlassModifier<S: Shape>: ViewModifier {
    let shape: S
    let interactive: Bool

    func body(content: Content) -> some View {
        if #available(iOS 26.0, macOS 26.0, *) {
            content.glassEffect(interactive ? .regular.interactive() : .regular, in: shape)
        } else {
            content.background(.ultraThinMaterial, in: shape)
        }
    }
}

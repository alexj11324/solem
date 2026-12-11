import SwiftUI

struct SolemGlassCircleButton<Label: View>: View {
    let action: () -> Void
    @ViewBuilder let label: () -> Label

    var body: some View {
        Group {
            if #available(iOS 26.0, *) {
                Button(action: action, label: label)
                    .buttonStyle(.glass)
                    .buttonBorderShape(.circle)
            } else {
                Button(action: action) {
                    label()
                        .background(.ultraThinMaterial, in: Circle())
                }
            }
        }
    }
}

extension View {
    @ViewBuilder
    func solemGlassEffect<S: Shape>(
        in shape: S,
        interactive: Bool = false,
        fallback material: Material = .ultraThinMaterial
    ) -> some View {
        if #available(iOS 26.0, *) {
            if interactive {
                self.glassEffect(.regular.interactive(), in: shape)
            } else {
                self.glassEffect(.regular, in: shape)
            }
        } else {
            self.background(material, in: shape)
        }
    }
}

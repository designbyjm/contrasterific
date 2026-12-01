import AppKit
import ContrastCore
import SwiftUI

enum Theme {
    /// One width for both views. Collapsed, the popover is just the bar; expanded, the details panel drops below it.
    static let popoverWidth: CGFloat = 840
    static let barHeight: CGFloat = 56

    /// Solid ground for controls that sit on the painted bar, so they stay readable on any pair.
    static let well = Color(nsColor: .textBackgroundColor).opacity(0.94)

    static let pass = Color(nsColor: adaptive(
        light: NSColor(srgbRed: 0.07, green: 0.45, blue: 0.27, alpha: 1),
        dark: NSColor(srgbRed: 0.55, green: 0.86, blue: 0.66, alpha: 1)
    ))

    static let fail = Color(nsColor: adaptive(
        light: NSColor(srgbRed: 0.70, green: 0.16, blue: 0.16, alpha: 1),
        dark: NSColor(srgbRed: 1.0, green: 0.58, blue: 0.54, alpha: 1)
    ))

    static let caution = Color(nsColor: adaptive(
        light: NSColor(srgbRed: 0.52, green: 0.34, blue: 0.04, alpha: 1),
        dark: NSColor(srgbRed: 0.98, green: 0.78, blue: 0.42, alpha: 1)
    ))

    static func tint(for level: ContrastLevel) -> Color {
        switch level {
        case .aaa, .aa:
            return pass
        case .aaLarge:
            return caution
        case .fail:
            return fail
        }
    }

    private static func adaptive(light: NSColor, dark: NSColor) -> NSColor {
        NSColor(name: nil, dynamicProvider: { appearance in
            if appearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua {
                return dark
            }
            return light
        })
    }
}

extension Color {
    init(rgb color: ContrastColor) {
        self.init(
            nsColor: NSColor(
                srgbRed: CGFloat(color.red),
                green: CGFloat(color.green),
                blue: CGFloat(color.blue),
                alpha: CGFloat(color.alpha)
            )
        )
    }
}

extension View {
    @ViewBuilder
    func onChangeCompat<Value: Equatable>(of value: Value, perform action: @escaping (Value) -> Void) -> some View {
        if #available(macOS 14, *) {
            self.onChange(of: value) { _, newValue in
                action(newValue)
            }
        } else {
            self.onChange(of: value, perform: action)
        }
    }
}

struct HeightKey: PreferenceKey {
    static var defaultValue: CGFloat = 0
    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) {
        value = max(value, nextValue())
    }
}

struct Checkerboard: View {
    var body: some View {
        Canvas { context, size in
            let cell: CGFloat = 4
            let columns = Int(ceil(size.width / cell))
            let rows = Int(ceil(size.height / cell))
            for row in 0..<rows {
                for column in 0..<columns where (row + column).isMultiple(of: 2) {
                    let rect = CGRect(
                        x: CGFloat(column) * cell,
                        y: CGFloat(row) * cell,
                        width: cell,
                        height: cell
                    )
                    context.fill(Path(rect), with: .color(Color.primary.opacity(0.16)))
                }
            }
        }
    }
}

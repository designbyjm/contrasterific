import AppKit
import ContrastCore

struct SampledColor {
    var color: ContrastColor
    var note: String?
}

enum ScreenColorSampler {
    static func convert(_ nsColor: NSColor) -> SampledColor? {
        guard let srgb = nsColor.usingColorSpace(.sRGB) else { return nil }
        let color = ContrastColor(
            red: Double(srgb.redComponent),
            green: Double(srgb.greenComponent),
            blue: Double(srgb.blueComponent),
            alpha: Double(srgb.alphaComponent)
        ).quantized()
        return SampledColor(color: color, note: note(for: nsColor.colorSpace))
    }

    private static func note(for space: NSColorSpace) -> String? {
        let label = space.localizedName ?? ""
        let folded = label.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: .current)
        if label.isEmpty || folded.contains("srgb") || folded.contains("device rgb") || folded.contains("generic rgb") {
            return nil
        }
        return "Picked in \(label) and converted to sRGB for the WCAG ratio."
    }
}

enum Clipboard {
    @discardableResult
    static func copy(_ text: String) -> Bool {
        let pasteboard = NSPasteboard.general
        pasteboard.clearContents()
        return pasteboard.setString(text, forType: .string)
    }
}

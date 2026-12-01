import Foundation

public enum ContrastLevel: String, Equatable, Sendable {
    case aaa = "AAA"
    case aa = "AA"
    case aaLarge = "AA Large"
    case fail = "Fail"
}

public struct ContrastCriterion: Equatable, Sendable, Identifiable {
    public enum Kind: String, Equatable, Sendable {
        case aaNormal
        case aaLarge
        case aaaNormal
        case aaaLarge
        case uiComponent
    }

    public let kind: Kind
    public let title: String
    public let threshold: Double
    public let passes: Bool

    public var id: String { kind.rawValue }

    public var thresholdText: String {
        String(format: "%.1f", threshold)
    }
}

public struct ContrastResult: Equatable, Sendable {
    public let ratio: Double
    public let level: ContrastLevel
    public let criteria: [ContrastCriterion]
    public let flattenedForeground: ContrastColor
    public let flattenedBackground: ContrastColor
    public let didComposite: Bool

    public init(foreground: ContrastColor, background: ContrastColor) {
        let flatBackground = background.flattenedForContrast()
        let flatForeground = foreground.composited(over: flatBackground).flattenedForContrast()
        let ratio = ContrastColor.ratio(flatForeground.relativeLuminance, flatBackground.relativeLuminance)
        self.ratio = ratio
        self.level = Self.level(for: ratio)
        self.flattenedForeground = flatForeground
        self.flattenedBackground = flatBackground
        self.didComposite = !foreground.isOpaque || !background.isOpaque
        self.criteria = [
            ContrastCriterion(
                kind: .aaNormal,
                title: "AA normal text",
                threshold: WCAG.aaNormal,
                passes: WCAG.meets(ratio, threshold: WCAG.aaNormal)
            ),
            ContrastCriterion(
                kind: .aaLarge,
                title: "AA large text",
                threshold: WCAG.aaLarge,
                passes: WCAG.meets(ratio, threshold: WCAG.aaLarge)
            ),
            ContrastCriterion(
                kind: .aaaNormal,
                title: "AAA normal text",
                threshold: WCAG.aaaNormal,
                passes: WCAG.meets(ratio, threshold: WCAG.aaaNormal)
            ),
            ContrastCriterion(
                kind: .aaaLarge,
                title: "AAA large text",
                threshold: WCAG.aaaLarge,
                passes: WCAG.meets(ratio, threshold: WCAG.aaaLarge)
            ),
            ContrastCriterion(
                kind: .uiComponent,
                title: "UI components",
                threshold: WCAG.uiComponent,
                passes: WCAG.meets(ratio, threshold: WCAG.uiComponent)
            )
        ]
    }

    /// Two decimals, truncated rather than rounded, so 4.497 shows 4.49 and never looks like a pass.
    public var ratioText: String {
        let truncated = ((ratio + 1e-9) * 100).rounded(.down) / 100
        return String(format: "%.2f", truncated)
    }

    public var compositeNote: String? {
        guard didComposite else { return nil }
        return "Translucent color is flattened before the ratio. Foreground is placed over the background. A translucent background is placed over white."
    }

    public static func level(for ratio: Double) -> ContrastLevel {
        if WCAG.meets(ratio, threshold: WCAG.aaaNormal) {
            return .aaa
        }
        if WCAG.meets(ratio, threshold: WCAG.aaNormal) {
            return .aa
        }
        if WCAG.meets(ratio, threshold: WCAG.aaLarge) {
            return .aaLarge
        }
        return .fail
    }
}

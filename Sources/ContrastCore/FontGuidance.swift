import Foundation

public enum WCAG {
    public static let aaNormal = 4.5
    public static let aaLarge = 3.0
    public static let aaaNormal = 7.0
    public static let aaaLarge = 4.5
    public static let uiComponent = 3.0

    /// WCAG large text is 18pt regular or 14pt bold. These are typographic points.
    public static let largeRegularPoints = 18.0
    public static let largeBoldPoints = 14.0

    /// CSS pixels. 1pt = 96/72 px, so 18pt is 24px and 14pt is 18.67px.
    public static func pixels(fromPoints points: Double) -> Double {
        points * 96.0 / 72.0
    }

    public static func points(fromPixels pixels: Double) -> Double {
        pixels * 72.0 / 96.0
    }

    public static func meets(_ ratio: Double, threshold: Double) -> Bool {
        ratio + 1e-9 >= threshold
    }

    public static func isLargeText(points: Double, isBold: Bool) -> Bool {
        let floor = isBold ? largeBoldPoints : largeRegularPoints
        return points + 1e-9 >= floor
    }
}

public enum WCAGFormat {
    /// U+00A0. Keeps a number on the same line as its unit.
    public static let noBreak = "\u{00A0}"

    public static func points(_ value: Double) -> String {
        number(value)
    }

    public static func pixels(_ value: Double) -> String {
        let hundredths = (value * 100).rounded() / 100
        return number(hundredths)
    }

    private static func number(_ value: Double) -> String {
        if abs(value - value.rounded()) < 0.001 {
            return String(format: "%.0f", value)
        }
        return String(format: "%.2f", value)
    }
}

public enum SizeRequirement: Equatable, Sendable {
    case anySize
    case atLeast(points: Double, pixels: Double)
    case unreachable

    public var shortLabel: String {
        switch self {
        case .anySize:
            return "Every size"
        case .atLeast(let points, let pixels):
            return "\(WCAGFormat.points(points)) pt · \(WCAGFormat.pixels(pixels)) px and up"
        case .unreachable:
            return "Not at any size"
        }
    }

    public func sentence(subject: String, level: String) -> String {
        switch self {
        case .anySize:
            return "\(subject) passes \(level) at every size."
        case .atLeast(let points, let pixels):
            let size = "\(WCAGFormat.points(points)) pt (\(WCAGFormat.pixels(pixels)) px)"
            return "\(subject) passes \(level) from \(size) upward. Below that, it fails."
        case .unreachable:
            return "\(subject) does not pass \(level) at any size."
        }
    }
}

public struct TypeRule: Equatable, Sendable, Identifiable {
    public let level: String
    public let weight: String
    public let requirement: SizeRequirement

    public var id: String { level + weight }
}

public struct FontGuidance: Equatable, Sendable {
    public let ratio: Double
    public let aaRegular: SizeRequirement
    public let aaBold: SizeRequirement
    public let aaaRegular: SizeRequirement
    public let aaaBold: SizeRequirement

    public init(ratio: Double) {
        self.ratio = ratio
        if WCAG.meets(ratio, threshold: WCAG.aaNormal) {
            aaRegular = .anySize
            aaBold = .anySize
        } else if WCAG.meets(ratio, threshold: WCAG.aaLarge) {
            aaRegular = Self.largeRegular
            aaBold = Self.largeBold
        } else {
            aaRegular = .unreachable
            aaBold = .unreachable
        }

        if WCAG.meets(ratio, threshold: WCAG.aaaNormal) {
            aaaRegular = .anySize
            aaaBold = .anySize
        } else if WCAG.meets(ratio, threshold: WCAG.aaaLarge) {
            aaaRegular = Self.largeRegular
            aaaBold = Self.largeBold
        } else {
            aaaRegular = .unreachable
            aaaBold = .unreachable
        }
    }

    public var rules: [TypeRule] {
        [
            TypeRule(level: "AA", weight: "Regular", requirement: aaRegular),
            TypeRule(level: "AA", weight: "Bold", requirement: aaBold),
            TypeRule(level: "AAA", weight: "Regular", requirement: aaaRegular),
            TypeRule(level: "AAA", weight: "Bold", requirement: aaaBold)
        ]
    }

    /// One line under the ratio. The WCAG rows carry the per-criterion size.
    /// Numbers and units are joined with no-break spaces so "18" never wraps away from "pt".
    public var headline: String {
        let nb = WCAGFormat.noBreak
        switch (aaRegular, aaaRegular) {
        case (.anySize, .anySize):
            return "Passes AA and AAA at every\(nb)size."
        case (.anySize, _):
            return "Passes AA at every size. AAA from 18\(nb)pt, or 14\(nb)pt\(nb)bold."
        case (.atLeast(_, _), .unreachable):
            return "Passes AA from 18\(nb)pt, or 14\(nb)pt\(nb)bold. Fails\(nb)AAA."
        case (.unreachable, _):
            return "Fails for text at every\(nb)size."
        default:
            return "Check each row for the size where this pair\(nb)passes."
        }
    }

    /// The three rows shown in the WCAG list: AA text, AAA text, UI components.
    public var rows: [WCAGRow] {
        [
            WCAGRow(
                kind: .aaText,
                title: "AA text",
                threshold: "4.5:1",
                status: Self.status(ratio, everySize: WCAG.aaNormal, large: WCAG.aaLarge),
                note: rowNote(for: .aaNormal)
            ),
            WCAGRow(
                kind: .aaaText,
                title: "AAA text",
                threshold: "7:1",
                status: Self.status(ratio, everySize: WCAG.aaaNormal, large: WCAG.aaaLarge),
                note: rowNote(for: .aaaNormal)
            ),
            WCAGRow(
                kind: .uiComponent,
                title: "UI components",
                threshold: "3:1",
                status: WCAG.meets(ratio, threshold: WCAG.uiComponent) ? .pass : .fail,
                note: rowNote(for: .uiComponent)
            )
        ]
    }

    private static func status(_ ratio: Double, everySize: Double, large: Double) -> RowStatus {
        if WCAG.meets(ratio, threshold: everySize) { return .pass }
        if WCAG.meets(ratio, threshold: large) { return .largeOnly }
        return .fail
    }

    /// Size clause for one WCAG row. UI contrast has no type size.
    public func rowNote(for kind: ContrastCriterion.Kind) -> String {
        switch kind {
        case .aaNormal, .aaLarge:
            return sizePhrase(
                passesAtEverySize: WCAG.meets(ratio, threshold: WCAG.aaNormal),
                passesWhenLarge: WCAG.meets(ratio, threshold: WCAG.aaLarge)
            )
        case .aaaNormal, .aaaLarge:
            return sizePhrase(
                passesAtEverySize: WCAG.meets(ratio, threshold: WCAG.aaaNormal),
                passesWhenLarge: WCAG.meets(ratio, threshold: WCAG.aaaLarge)
            )
        case .uiComponent:
            return "icons, borders, focus rings"
        }
    }

    private func sizePhrase(passesAtEverySize: Bool, passesWhenLarge: Bool) -> String {
        let nb = WCAGFormat.noBreak
        if passesAtEverySize {
            return "any size"
        }
        if passesWhenLarge {
            return "18\(nb)pt+ or 14\(nb)pt+\(nb)bold"
        }
        return "not at any size"
    }

    public var prose: String {
        switch (aaRegular, aaBold, aaaRegular, aaaBold) {
        case (.anySize, .anySize, .anySize, .anySize):
            return "Regular and bold text pass AA and AAA at every size."
        case (.anySize, .anySize, .atLeast(let regularPoints, let regularPixels), .atLeast(let boldPoints, let boldPixels)):
            let regular = "\(WCAGFormat.points(regularPoints)) pt (\(WCAGFormat.pixels(regularPixels)) px)"
            let bold = "\(WCAGFormat.points(boldPoints)) pt (\(WCAGFormat.pixels(boldPixels)) px)"
            return "Regular and bold text pass AA at every size. AAA passes from \(regular) regular, or \(bold) bold, upward. Below those sizes, AAA fails."
        case (.atLeast(let regularPoints, let regularPixels), .atLeast(let boldPoints, let boldPixels), .unreachable, .unreachable):
            let regular = "\(WCAGFormat.points(regularPoints)) pt (\(WCAGFormat.pixels(regularPixels)) px)"
            let bold = "\(WCAGFormat.points(boldPoints)) pt (\(WCAGFormat.pixels(boldPixels)) px)"
            return "Regular text passes AA from \(regular) upward, and fails below that. Bold text passes AA from \(bold) upward, and fails below that. AAA does not pass at any size."
        case (.unreachable, .unreachable, .unreachable, .unreachable):
            return "Regular and bold text fail AA and AAA at every size. UI components fail too, because the ratio is under 3:1."
        default:
            return [
                aaRegular.sentence(subject: "Regular text", level: "AA"),
                aaBold.sentence(subject: "Bold text", level: "AA"),
                aaaRegular.sentence(subject: "Regular text", level: "AAA"),
                aaaBold.sentence(subject: "Bold text", level: "AAA")
            ].joined(separator: " ")
        }
    }

    private static var largeRegular: SizeRequirement {
        .atLeast(
            points: WCAG.largeRegularPoints,
            pixels: WCAG.pixels(fromPoints: WCAG.largeRegularPoints)
        )
    }

    private static var largeBold: SizeRequirement {
        .atLeast(
            points: WCAG.largeBoldPoints,
            pixels: WCAG.pixels(fromPoints: WCAG.largeBoldPoints)
        )
    }
}

public struct TextSampleCheck: Equatable, Sendable {
    public let points: Double
    public let pixels: Double
    public let weight: TextWeight
    public let isLargeText: Bool
    public let passesAA: Bool
    public let passesAAA: Bool

    public init(points: Double, weight: TextWeight, ratio: Double) {
        self.points = points
        self.pixels = WCAG.pixels(fromPoints: points)
        self.weight = weight
        let large = WCAG.isLargeText(points: points, isBold: weight.countsAsBold)
        self.isLargeText = large
        let aaThreshold = large ? WCAG.aaLarge : WCAG.aaNormal
        let aaaThreshold = large ? WCAG.aaaLarge : WCAG.aaaNormal
        self.passesAA = WCAG.meets(ratio, threshold: aaThreshold)
        self.passesAAA = WCAG.meets(ratio, threshold: aaaThreshold)
    }

    public var caption: String {
        let nb = WCAGFormat.noBreak
        let size = "\(WCAGFormat.points(points))\(nb)pt \(weight.label) (\(WCAGFormat.pixels(pixels))\(nb)px)"
        let scale = isLargeText ? ", large text" : ""
        let aa = passesAA ? "Passes AA" : "Fails AA"
        let aaa = passesAAA ? "passes\(nb)AAA" : "fails\(nb)AAA"
        let semibold = weight == .semibold ? " Semibold counts as\(nb)regular." : ""
        return "\(size)\(scale). \(aa), \(aaa).\(semibold)"
    }
}

public enum RowStatus: String, Equatable, Sendable {
    case pass
    case largeOnly
    case fail

    public var label: String {
        switch self {
        case .pass:
            return "Pass"
        case .largeOnly:
            return "Large only"
        case .fail:
            return "Fail"
        }
    }
}

public struct WCAGRow: Equatable, Sendable, Identifiable {
    public enum Kind: String, Equatable, Sendable {
        case aaText
        case aaaText
        case uiComponent
    }

    public let kind: Kind
    public let title: String
    public let threshold: String
    public let status: RowStatus
    public let note: String

    public var id: String { kind.rawValue }
}

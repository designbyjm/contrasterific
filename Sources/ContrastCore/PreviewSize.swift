import Foundation

/// Typographic weight for the sample. WCAG counts bold as weight 700 or heavier,
/// so semibold stays on the regular large-text rule (18 pt, not 14 pt).
public enum TextWeight: String, Codable, Equatable, Sendable {
    case regular
    case semibold
    case bold

    public var countsAsBold: Bool {
        self == .bold
    }

    public var label: String {
        switch self {
        case .regular:
            return "regular"
        case .semibold:
            return "semibold"
        case .bold:
            return "bold"
        }
    }
}

public enum PreviewUnit: String, Codable, Equatable, Sendable {
    case points
    case pixels
}

public enum PreviewSizeOutcome: Equatable, Sendable {
    case value(points: Double, unit: PreviewUnit)
    case incomplete
    case invalid
}

public enum PreviewSize {
    /// Interpret a size field. A bare number uses `unit`. A suffix of `pt`, `pts`, or `px` selects the unit.
    /// `14.` and `14p` stay incomplete so a half-typed value is not rejected.
    public static func interpret(_ text: String, unit: PreviewUnit) -> PreviewSizeOutcome {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty {
            return .incomplete
        }
        let folded = trimmed.lowercased()
        var index = folded.startIndex
        var sawDigit = false
        var sawDot = false
        while index < folded.endIndex {
            let character = folded[index]
            if character.isNumber {
                sawDigit = true
                index = folded.index(after: index)
            } else if character == ".", !sawDot {
                sawDot = true
                index = folded.index(after: index)
            } else {
                break
            }
        }
        if index == folded.startIndex || !sawDigit {
            return .invalid
        }
        let numberPart = String(folded[..<index])
        let suffix = folded[index...].trimmingCharacters(in: .whitespacesAndNewlines)
        if numberPart.hasSuffix(".") {
            return suffix.isEmpty ? .incomplete : .invalid
        }
        let resolved: PreviewUnit
        if suffix.isEmpty {
            resolved = unit
        } else if suffix == "pt" || suffix == "pts" {
            resolved = .points
        } else if suffix == "px" {
            resolved = .pixels
        } else if isIncompleteUnit(suffix) {
            return .incomplete
        } else {
            return .invalid
        }
        guard let number = Double(numberPart), number.isFinite, number > 0 else {
            return .invalid
        }
        let points = resolved == .points ? number : WCAG.points(fromPixels: number)
        return .value(points: points, unit: resolved)
    }

    public static func format(points: Double, unit: PreviewUnit) -> String {
        switch unit {
        case .points:
            return WCAGFormat.points(points)
        case .pixels:
            return WCAGFormat.pixels(WCAG.pixels(fromPoints: points))
        }
    }

    private static func isIncompleteUnit(_ text: String) -> Bool {
        ["pt", "pts", "px"].contains { $0.hasPrefix(text) && $0.count > text.count }
    }
}

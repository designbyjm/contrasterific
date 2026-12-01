import Foundation

public enum ColorParseOutcome: Equatable, Sendable {
    case color(ContrastColor)
    case incomplete
    case invalid
}

extension ContrastColor {
    /// Parses a committed color. Short hex (`#RGB`, `#RGBA`) is accepted.
    public static func parse(_ text: String) -> ContrastColor? {
        if case let .color(color) = interpret(text, allowShortHex: true) {
            return color
        }
        return nil
    }

    /// Parses `#RGB`, `#RGBA`, `#RRGGBB`, `#RRGGBBAA`, with or without `#`,
    /// plus `rgb()` and `rgba()` in comma or space syntax, including `%` and `/ alpha`.
    ///
    /// Pass `allowShortHex: false` while someone is still typing a six-digit hex,
    /// so `#FC4` stays incomplete instead of becoming `#FFCC44`.
    public static func interpret(_ text: String, allowShortHex: Bool = true) -> ColorParseOutcome {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty {
            return .incomplete
        }
        if trimmed.lowercased().hasPrefix("rgb") {
            return interpretFunction(trimmed)
        }
        return interpretHex(trimmed, allowShortHex: allowShortHex)
    }

    private static func interpretHex(_ text: String, allowShortHex: Bool) -> ColorParseOutcome {
        var body = text
        if body.hasPrefix("#") {
            body.removeFirst()
        }
        if body.isEmpty {
            return .incomplete
        }
        let scalars = body.unicodeScalars
        guard scalars.allSatisfy(isHexDigit) else {
            return .invalid
        }
        switch body.count {
        case 6, 8:
            guard let color = color(fromHexDigits: body) else { return .invalid }
            return .color(color)
        case 3, 4:
            guard allowShortHex else { return .incomplete }
            guard let color = color(fromHexDigits: expandShortHex(body)) else { return .invalid }
            return .color(color)
        case 1, 2, 5, 7:
            return .incomplete
        default:
            return .invalid
        }
    }

    private static func interpretFunction(_ text: String) -> ColorParseOutcome {
        guard let open = text.firstIndex(of: "(") else {
            let name = text.lowercased().filter { !$0.isWhitespace }
            if name == "rgb" || name == "rgba" {
                return .incomplete
            }
            return .invalid
        }
        let name = text[..<open].lowercased().filter { !$0.isWhitespace }
        guard name == "rgb" || name == "rgba" else {
            return .invalid
        }
        guard let close = text.lastIndex(of: ")") else {
            let partial = text[text.index(after: open)...]
            return partial.allSatisfy(isLegalFunctionCharacter) ? .incomplete : .invalid
        }
        let trailing = text[text.index(after: close)...].trimmingCharacters(in: .whitespacesAndNewlines)
        if !trailing.isEmpty {
            return .invalid
        }
        let inside = String(text[text.index(after: open)..<close])
        return parseComponents(inside, requireAlpha: name == "rgba")
    }

    private static func parseComponents(_ inside: String, requireAlpha: Bool) -> ColorParseOutcome {
        let colorParts: [String]
        let alphaToken: String?
        if let slash = inside.firstIndex(of: "/") {
            let main = String(inside[..<slash])
            alphaToken = String(inside[inside.index(after: slash)...]).trimmingCharacters(in: .whitespacesAndNewlines)
            colorParts = splitComponents(main)
        } else {
            let all = splitComponents(inside)
            if all.count == 4 {
                colorParts = Array(all.prefix(3))
                alphaToken = all[3]
            } else if all.count == 3 {
                colorParts = all
                alphaToken = nil
            } else {
                return .invalid
            }
        }
        if requireAlpha && (alphaToken == nil || alphaToken?.isEmpty == true) {
            return .invalid
        }
        guard colorParts.count == 3,
              let red = colorChannel(colorParts[0]),
              let green = colorChannel(colorParts[1]),
              let blue = colorChannel(colorParts[2]) else {
            return .invalid
        }
        let alpha: Double
        if let alphaToken {
            guard let parsed = alphaChannel(alphaToken) else { return .invalid }
            alpha = parsed
        } else {
            alpha = 1
        }
        return .color(ContrastColor(red: red, green: green, blue: blue, alpha: alpha).quantized())
    }

    private static func splitComponents(_ text: String) -> [String] {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty {
            return []
        }
        if trimmed.contains(",") {
            return trimmed.split(separator: ",", omittingEmptySubsequences: false).map {
                $0.trimmingCharacters(in: .whitespacesAndNewlines)
            }
        }
        return trimmed.split(whereSeparator: { $0.isWhitespace }).map(String.init)
    }

    private static func colorChannel(_ token: String) -> Double? {
        let trimmed = token.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.hasSuffix("%") {
            guard let number = Double(trimmed.dropLast()), number >= 0, number <= 100 else { return nil }
            return number / 100
        }
        guard let number = Double(trimmed), number >= 0, number <= 255 else { return nil }
        return number / 255
    }

    private static func alphaChannel(_ token: String) -> Double? {
        let trimmed = token.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty {
            return nil
        }
        if trimmed.hasSuffix("%") {
            guard let number = Double(trimmed.dropLast()), number >= 0, number <= 100 else { return nil }
            return number / 100
        }
        guard let number = Double(trimmed), number >= 0, number <= 1 else { return nil }
        return number
    }

    private static func color(fromHexDigits digits: String) -> ContrastColor? {
        guard digits.count == 6 || digits.count == 8 else { return nil }
        func pair(at index: Int) -> Int? {
            let start = digits.index(digits.startIndex, offsetBy: index * 2)
            let end = digits.index(start, offsetBy: 2)
            return Int(digits[start..<end], radix: 16)
        }
        guard let red = pair(at: 0), let green = pair(at: 1), let blue = pair(at: 2) else { return nil }
        let alphaByte = digits.count == 8 ? pair(at: 3) : 255
        guard let alphaByte else { return nil }
        return ContrastColor(srgb8: red, green: green, blue: blue, alpha: Double(alphaByte) / 255)
    }

    private static func expandShortHex(_ digits: String) -> String {
        digits.reduce(into: "") { result, character in
            result.append(character)
            result.append(character)
        }
    }

    private static func isHexDigit(_ scalar: Unicode.Scalar) -> Bool {
        (scalar >= "0" && scalar <= "9")
            || (scalar >= "a" && scalar <= "f")
            || (scalar >= "A" && scalar <= "F")
    }

    private static func isLegalFunctionCharacter(_ character: Character) -> Bool {
        if character.isWhitespace || character.isNumber {
            return true
        }
        return character == "," || character == "." || character == "%" || character == "/" || character == "+" || character == "-"
    }
}

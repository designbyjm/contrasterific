import Foundation

/// How a color is written to the clipboard, and how the hex fields display it.
public struct HexCopyStyle: Hashable, Codable, Sendable {
    public var includeHash: Bool
    public var uppercase: Bool

    public init(includeHash: Bool = true, uppercase: Bool = true) {
        self.includeHash = includeHash
        self.uppercase = uppercase
    }

    /// `#2D2D31`
    public static let standard = HexCopyStyle(includeHash: true, uppercase: true)

    public func string(from color: ContrastColor) -> String {
        let digits = uppercase ? color.hexDigits : color.hexDigits.lowercased()
        if includeHash {
            return "#" + digits
        }
        return digits
    }

    public func pairString(foreground: ContrastColor, background: ContrastColor) -> String {
        "Foreground \(string(from: foreground))\nBackground \(string(from: background))"
    }
}

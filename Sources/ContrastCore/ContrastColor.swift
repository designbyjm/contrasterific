#if canImport(Darwin)
import Darwin
#elseif canImport(Glibc)
import Glibc
#endif
import Foundation

/// An sRGB color. Channels are gamma-encoded, 0...1, not linear light.
///
/// Contrast math follows WCAG 2.x: linearize each channel, then relative
/// luminance, then the contrast ratio. After blending, channels are quantized
/// to 8-bit so the ratio matches the hex digits on screen.
///
/// The type is named ContrastColor because AppKit imports the QuickDraw
/// RGBColor struct, and those two names are ambiguous in the app target.
public struct ContrastColor: Hashable, Codable, Sendable {
    public var red: Double
    public var green: Double
    public var blue: Double
    public var alpha: Double

    public init(red: Double, green: Double, blue: Double, alpha: Double = 1) {
        self.red = Self.clampUnit(red)
        self.green = Self.clampUnit(green)
        self.blue = Self.clampUnit(blue)
        self.alpha = Self.clampUnit(alpha)
    }

    public init(srgb8 red: Int, green: Int, blue: Int, alpha: Double = 1) {
        self.init(
            red: Self.unit(fromByte: red),
            green: Self.unit(fromByte: green),
            blue: Self.unit(fromByte: blue),
            alpha: alpha
        )
    }

    public static let black = ContrastColor(srgb8: 0, green: 0, blue: 0)
    public static let white = ContrastColor(srgb8: 255, green: 255, blue: 255)

    public var srgb8: (red: Int, green: Int, blue: Int, alpha: Int) {
        (Self.byte(red), Self.byte(green), Self.byte(blue), Self.byte(alpha))
    }

    public var isOpaque: Bool { srgb8.alpha == 255 }

    /// Uppercase hex digits, six when opaque and eight when the alpha is not 255.
    public var hexDigits: String {
        let channels = srgb8
        if channels.alpha == 255 {
            return String(format: "%02X%02X%02X", channels.red, channels.green, channels.blue)
        }
        return String(format: "%02X%02X%02X%02X", channels.red, channels.green, channels.blue, channels.alpha)
    }

    public func quantized() -> ContrastColor {
        let channels = srgb8
        return ContrastColor(
            red: Double(channels.red) / 255,
            green: Double(channels.green) / 255,
            blue: Double(channels.blue) / 255,
            alpha: Double(channels.alpha) / 255
        )
    }

    /// WCAG 2.x relative luminance of the stored channels. Alpha is ignored.
    public var relativeLuminance: Double {
        let r = Self.linearize(red)
        let g = Self.linearize(green)
        let b = Self.linearize(blue)
        return 0.2126 * r + 0.7152 * g + 0.0722 * b
    }

    /// Straight-alpha composite in gamma-encoded sRGB. A translucent destination
    /// is placed over white first, because the page behind it is unknown.
    public func composited(over destination: ContrastColor) -> ContrastColor {
        let base: ContrastColor
        if destination.alpha >= 1 {
            base = destination
        } else {
            base = destination.composited(over: .white)
        }
        let coverage = alpha
        return ContrastColor(
            red: red * coverage + base.red * (1 - coverage),
            green: green * coverage + base.green * (1 - coverage),
            blue: blue * coverage + base.blue * (1 - coverage),
            alpha: 1
        )
    }

    /// Opaque 8-bit color used for the ratio. Translucent colors are placed over white.
    public func flattenedForContrast() -> ContrastColor {
        let opaque = alpha >= 1 ? ContrastColor(red: red, green: green, blue: blue, alpha: 1) : composited(over: .white)
        return opaque.quantized()
    }

    /// Contrast ratio of this color (as foreground) against `other` (as background).
    /// The ratio is symmetric. Translucent foreground is composited over the background first.
    public func contrastRatio(against other: ContrastColor) -> Double {
        let background = other.flattenedForContrast()
        let foreground = composited(over: background).flattenedForContrast()
        return Self.ratio(foreground.relativeLuminance, background.relativeLuminance)
    }

    public static func ratio(_ first: Double, _ second: Double) -> Double {
        let lighter = max(first, second)
        let darker = min(first, second)
        return (lighter + 0.05) / (darker + 0.05)
    }

    /// WCAG 2.x sRGB to linear. `channel` is 0...1 gamma-encoded.
    public static func linearize(_ channel: Double) -> Double {
        if channel <= 0.04045 {
            return channel / 12.92
        }
        return pow((channel + 0.055) / 1.055, 2.4)
    }

    private static func clampUnit(_ value: Double) -> Double {
        guard value.isFinite else { return 0 }
        return min(1, max(0, value))
    }

    private static func unit(fromByte byte: Int) -> Double {
        Double(min(255, max(0, byte))) / 255
    }

    private static func byte(_ channel: Double) -> Int {
        let scaled = (clampUnit(channel) * 255).rounded()
        return Int(min(255, max(0, scaled)))
    }
}

public struct ColorPair: Hashable, Codable, Sendable {
    public var foreground: ContrastColor
    public var background: ContrastColor

    public init(foreground: ContrastColor, background: ContrastColor) {
        self.foreground = foreground
        self.background = background
    }

    /// Stable identity of the 8-bit colors, including alpha when it is not opaque.
    public var identity: String {
        foreground.hexDigits + "/" + background.hexDigits
    }
}

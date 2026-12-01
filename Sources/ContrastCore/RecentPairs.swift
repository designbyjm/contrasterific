import Foundation

public enum RecentPairs {
    public static let limit = 8

    /// Puts `pair` first and drops older duplicates of the same 8-bit colors.
    /// A swapped pair is kept, because foreground and background are different jobs.
    public static func remembering(_ pair: ColorPair, in existing: [ColorPair]) -> [ColorPair] {
        let rest = existing.filter { $0.identity != pair.identity }
        return Array(([pair] + rest).prefix(limit))
    }
}

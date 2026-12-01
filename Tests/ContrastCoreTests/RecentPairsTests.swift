import XCTest
@testable import ContrastCore

final class RecentPairsTests: XCTestCase {
    func testNewestPairIsFirstAndDuplicatesMoveForward() {
        let first = pair(0x11, 0x22)
        let second = pair(0x33, 0x44)
        var recent = RecentPairs.remembering(first, in: [])
        recent = RecentPairs.remembering(second, in: recent)
        recent = RecentPairs.remembering(first, in: recent)
        XCTAssertEqual(recent.map(\.identity), [first.identity, second.identity])
    }

    func testLimitDropsTheOldest() {
        var recent: [ColorPair] = []
        for value in 0..<10 {
            recent = RecentPairs.remembering(pair(value, 0xFF), in: recent)
        }
        XCTAssertEqual(recent.count, RecentPairs.limit)
        XCTAssertEqual(recent.first?.identity, pair(9, 0xFF).identity)
        XCTAssertFalse(recent.contains { $0.identity == pair(0, 0xFF).identity })
        XCTAssertFalse(recent.contains { $0.identity == pair(1, 0xFF).identity })
    }

    func testSwappedPairIsDistinct() {
        let forward = pair(0xFC, 0x2D)
        let backward = ColorPair(
            foreground: ContrastColor(srgb8: 0x2D, green: 0x2D, blue: 0x2D),
            background: ContrastColor(srgb8: 0xFC, green: 0xFC, blue: 0xFC)
        )
        let recent = RecentPairs.remembering(backward, in: [forward])
        XCTAssertEqual(recent.count, 2)
    }

    private func pair(_ foreground: Int, _ background: Int) -> ColorPair {
        ColorPair(
            foreground: ContrastColor(srgb8: foreground, green: foreground, blue: foreground),
            background: ContrastColor(srgb8: background, green: background, blue: background)
        )
    }
}

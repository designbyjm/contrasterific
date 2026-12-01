import XCTest
@testable import ContrastCore

final class HexCopyStyleTests: XCTestCase {
    private let ink = ContrastColor(srgb8: 0x2D, green: 0x2D, blue: 0x31)
    private let coral = ContrastColor(srgb8: 0xFC, green: 0x41, blue: 0x4A)

    func testStandardMatchesTheClipboardExample() {
        XCTAssertEqual(HexCopyStyle.standard.string(from: ink), "#2D2D31")
        XCTAssertEqual(HexCopyStyle.standard.string(from: coral), "#FC414A")
    }

    func testFormatOptions() {
        XCTAssertEqual(HexCopyStyle(includeHash: false, uppercase: true).string(from: ink), "2D2D31")
        XCTAssertEqual(HexCopyStyle(includeHash: true, uppercase: false).string(from: ink), "#2d2d31")
        XCTAssertEqual(HexCopyStyle(includeHash: false, uppercase: false).string(from: ink), "2d2d31")
    }

    func testPairStringLabelsEachColor() {
        let text = HexCopyStyle.standard.pairString(foreground: coral, background: ink)
        XCTAssertEqual(text, "Foreground #FC414A\nBackground #2D2D31")
    }

    func testPairRespectsTheFormat() {
        let style = HexCopyStyle(includeHash: false, uppercase: false)
        XCTAssertEqual(
            style.pairString(foreground: coral, background: ink),
            "Foreground fc414a\nBackground 2d2d31"
        )
    }

    func testTranslucentCopyKeepsAlpha() {
        let color = ContrastColor(srgb8: 0xFC, green: 0x41, blue: 0x4A, alpha: 128.0 / 255.0)
        XCTAssertEqual(HexCopyStyle.standard.string(from: color), "#FC414A80")
    }
}

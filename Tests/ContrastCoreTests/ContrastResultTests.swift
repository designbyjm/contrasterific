import XCTest
@testable import ContrastCore

final class ContrastResultTests: XCTestCase {
    func testReferencePairRating() {
        let result = ContrastResult(
            foreground: ContrastColor(srgb8: 0xFC, green: 0x41, blue: 0x4A),
            background: ContrastColor(srgb8: 0x2D, green: 0x2D, blue: 0x31)
        )
        XCTAssertEqual(result.ratioText, "3.91")
        XCTAssertEqual(result.level, .aaLarge)
        XCTAssertFalse(result.didComposite)
        XCTAssertNil(result.compositeNote)
        XCTAssertEqual(passes(result, .aaNormal), false)
        XCTAssertEqual(passes(result, .aaLarge), true)
        XCTAssertEqual(passes(result, .aaaNormal), false)
        XCTAssertEqual(passes(result, .aaaLarge), false)
        XCTAssertEqual(passes(result, .uiComponent), true)
    }

    func testLevelBands() {
        XCTAssertEqual(level(0x00, on: 0xFF), .aaa)
        XCTAssertEqual(level(0x59, on: 0xFF), .aaa)
        XCTAssertEqual(level(0x5A, on: 0xFF), .aa)
        XCTAssertEqual(level(0x76, on: 0xFF), .aa)
        XCTAssertEqual(level(0x77, on: 0xFF), .aaLarge)
        XCTAssertEqual(level(0x94, on: 0xFF), .aaLarge)
        XCTAssertEqual(level(0x95, on: 0xFF), .fail)
        XCTAssertEqual(ContrastResult.level(for: 21), .aaa)
        XCTAssertEqual(ContrastResult.level(for: 4.5), .aa)
        XCTAssertEqual(ContrastResult.level(for: 4.499), .aaLarge)
        XCTAssertEqual(ContrastResult.level(for: 3), .aaLarge)
        XCTAssertEqual(ContrastResult.level(for: 2.999), .fail)
        XCTAssertEqual(ContrastResult.level(for: 7), .aaa)
    }

    func testDisplayTruncatesSoAFailNeverShowsAsAPass() {
        let result = ContrastResult(
            foreground: ContrastColor(srgb8: 0x77, green: 0x77, blue: 0x77),
            background: .white
        )
        XCTAssertEqual(result.ratioText, "4.47")
        XCTAssertFalse(passes(result, .aaNormal))
        XCTAssertTrue(passes(result, .aaLarge))
    }

    func testCompositeNoteAppearsForAlpha() {
        let result = ContrastResult(
            foreground: ContrastColor(srgb8: 0, green: 0, blue: 0, alpha: 0.5),
            background: .white
        )
        XCTAssertTrue(result.didComposite)
        XCTAssertNotNil(result.compositeNote)
        XCTAssertEqual(result.flattenedForeground.hexDigits, "808080")
    }

    private func level(_ foreground: Int, on background: Int) -> ContrastLevel {
        ContrastResult(
            foreground: ContrastColor(srgb8: foreground, green: foreground, blue: foreground),
            background: ContrastColor(srgb8: background, green: background, blue: background)
        ).level
    }

    private func passes(_ result: ContrastResult, _ kind: ContrastCriterion.Kind) -> Bool {
        result.criteria.first { $0.kind == kind }?.passes ?? false
    }
}

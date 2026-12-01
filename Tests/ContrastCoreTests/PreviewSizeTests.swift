import XCTest
@testable import ContrastCore

final class PreviewSizeTests: XCTestCase {
    func testBareNumberUsesTheSelectedUnit() {
        XCTAssertEqual(PreviewSize.interpret("14", unit: .points), .value(points: 14, unit: .points))
        XCTAssertEqual(PreviewSize.interpret("14", unit: .pixels), .value(points: 10.5, unit: .pixels))
        XCTAssertEqual(PreviewSize.interpret("  18.0  ", unit: .points), .value(points: 18, unit: .points))
    }

    func testExplicitUnitOverridesTheToggle() {
        XCTAssertEqual(PreviewSize.interpret("14px", unit: .points), .value(points: 10.5, unit: .pixels))
        XCTAssertEqual(PreviewSize.interpret("14 px", unit: .points), .value(points: 10.5, unit: .pixels))
        XCTAssertEqual(PreviewSize.interpret("10.5pt", unit: .pixels), .value(points: 10.5, unit: .points))
        XCTAssertEqual(PreviewSize.interpret("10.5 pt", unit: .pixels), .value(points: 10.5, unit: .points))
        XCTAssertEqual(PreviewSize.interpret("12pts", unit: .pixels), .value(points: 12, unit: .points))
        XCTAssertEqual(PreviewSize.interpret("14PX", unit: .points), .value(points: 10.5, unit: .pixels))
    }

    func testIncompleteAndInvalid() {
        XCTAssertEqual(PreviewSize.interpret("", unit: .points), .incomplete)
        XCTAssertEqual(PreviewSize.interpret("14.", unit: .points), .incomplete)
        XCTAssertEqual(PreviewSize.interpret("14p", unit: .points), .incomplete)
        XCTAssertEqual(PreviewSize.interpret(".5", unit: .points), .value(points: 0.5, unit: .points))
        XCTAssertEqual(PreviewSize.interpret("pt", unit: .points), .invalid)
        XCTAssertEqual(PreviewSize.interpret("14em", unit: .points), .invalid)
        XCTAssertEqual(PreviewSize.interpret("0", unit: .points), .invalid)
        XCTAssertEqual(PreviewSize.interpret("-2", unit: .points), .invalid)
        XCTAssertEqual(PreviewSize.interpret("14.pt", unit: .points), .invalid)
    }

    func testFormatRoundTrip() {
        XCTAssertEqual(PreviewSize.format(points: 18, unit: .points), "18")
        XCTAssertEqual(PreviewSize.format(points: 18, unit: .pixels), "24")
        XCTAssertEqual(PreviewSize.format(points: 14, unit: .pixels), "18.67")
        XCTAssertEqual(PreviewSize.format(points: 10.5, unit: .points), "10.50")
    }

    func testSemiboldIsNotWCAGBold() {
        XCTAssertFalse(TextWeight.semibold.countsAsBold)
        XCTAssertTrue(TextWeight.bold.countsAsBold)
        XCTAssertFalse(WCAG.isLargeText(points: 14, isBold: TextWeight.semibold.countsAsBold))
        XCTAssertTrue(WCAG.isLargeText(points: 14, isBold: TextWeight.bold.countsAsBold))
    }
}

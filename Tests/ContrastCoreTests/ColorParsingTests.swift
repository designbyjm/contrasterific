import XCTest
@testable import ContrastCore

final class ColorParsingTests: XCTestCase {
    func testHexForms() {
        XCTAssertEqual(ContrastColor.parse("#FC414A")?.hexDigits, "FC414A")
        XCTAssertEqual(ContrastColor.parse("fc414a")?.hexDigits, "FC414A")
        XCTAssertEqual(ContrastColor.parse("  #fc414a  ")?.hexDigits, "FC414A")
        XCTAssertEqual(ContrastColor.parse("#abc")?.hexDigits, "AABBCC")
        XCTAssertEqual(ContrastColor.parse("#ABC")?.hexDigits, "AABBCC")
        XCTAssertEqual(ContrastColor.parse("#abcd")?.hexDigits, "AABBCCDD")
        XCTAssertEqual(ContrastColor.parse("#fc414a80")?.hexDigits, "FC414A80")
    }

    func testShortHexStaysIncompleteWhileTyping() {
        XCTAssertEqual(ContrastColor.interpret("#FC4", allowShortHex: false), .incomplete)
        XCTAssertEqual(ContrastColor.interpret("FC4", allowShortHex: false), .incomplete)
        XCTAssertEqual(ContrastColor.interpret("#FC41", allowShortHex: false), .incomplete)
        if case let .color(color) = ContrastColor.interpret("#FC4", allowShortHex: true) {
            XCTAssertEqual(color.hexDigits, "FFCC44")
        } else {
            XCTFail("Expected #FC4 to expand once the entry is committed")
        }
    }

    func testIncompleteAndInvalidHex() {
        XCTAssertEqual(ContrastColor.interpret(""), .incomplete)
        XCTAssertEqual(ContrastColor.interpret("#"), .incomplete)
        XCTAssertEqual(ContrastColor.interpret("F"), .incomplete)
        XCTAssertEqual(ContrastColor.interpret("#GG0000"), .invalid)
        XCTAssertEqual(ContrastColor.interpret("red"), .invalid)
        XCTAssertEqual(ContrastColor.interpret("#1234567"), .incomplete)
        XCTAssertEqual(ContrastColor.interpret("#123456789"), .invalid)
    }

    func testRGBFunctions() {
        XCTAssertEqual(ContrastColor.parse("rgb(252, 65, 74)")?.hexDigits, "FC414A")
        XCTAssertEqual(ContrastColor.parse("rgb(252,65,74)")?.hexDigits, "FC414A")
        XCTAssertEqual(ContrastColor.parse("rgb(252 65 74)")?.hexDigits, "FC414A")
        XCTAssertEqual(ContrastColor.parse("RGB(252, 65, 74)")?.hexDigits, "FC414A")
        XCTAssertEqual(ContrastColor.parse("rgba(252, 65, 74, 1)")?.hexDigits, "FC414A")
        XCTAssertEqual(ContrastColor.parse("rgb(252 65 74 / 1)")?.hexDigits, "FC414A")
        XCTAssertEqual(ContrastColor.parse("rgb(100%, 0%, 0%)")?.hexDigits, "FF0000")
        XCTAssertEqual(ContrastColor.parse("rgb(45, 45, 49)")?.hexDigits, "2D2D31")
        XCTAssertEqual(ContrastColor.parse("rgb(252 65 74 / 50%)")?.hexDigits, "FC414A80")
        XCTAssertEqual(ContrastColor.parse("rgba(252, 65, 74, 0.5)")?.hexDigits, "FC414A80")
    }

    func testRGBIncompleteAndInvalid() {
        XCTAssertEqual(ContrastColor.interpret("rgb"), .incomplete)
        XCTAssertEqual(ContrastColor.interpret("rgb("), .incomplete)
        XCTAssertEqual(ContrastColor.interpret("rgb(252, 65"), .incomplete)
        XCTAssertEqual(ContrastColor.interpret("rgb(252, 65, 74"), .incomplete)
        XCTAssertEqual(ContrastColor.interpret("rgb()"), .invalid)
        XCTAssertEqual(ContrastColor.interpret("rgb(256, 0, 0)"), .invalid)
        XCTAssertEqual(ContrastColor.interpret("rgb(-1, 0, 0)"), .invalid)
        XCTAssertEqual(ContrastColor.interpret("rgba(252, 65, 74)"), .invalid)
        XCTAssertEqual(ContrastColor.interpret("rgb(252, 65, 74, 2)"), .invalid)
        XCTAssertEqual(ContrastColor.interpret("rgb(252, 65, 74) extra"), .invalid)
    }
}

import XCTest
@testable import ContrastCore

final class ContrastColorTests: XCTestCase {
    func testWhiteAndBlackLuminance() {
        XCTAssertEqual(ContrastColor.white.relativeLuminance, 1, accuracy: 1e-12)
        XCTAssertEqual(ContrastColor.black.relativeLuminance, 0, accuracy: 1e-12)
    }

    func testBlackOnWhiteIs21() {
        let ratio = ContrastColor.black.contrastRatio(against: .white)
        XCTAssertEqual(ratio, 21, accuracy: 1e-12)
        XCTAssertEqual(ContrastColor.white.contrastRatio(against: .black), ratio, accuracy: 1e-12)
    }

    func testIdenticalColorsAre1() {
        let ink = ContrastColor(srgb8: 0x2D, green: 0x2D, blue: 0x31)
        XCTAssertEqual(ink.contrastRatio(against: ink), 1, accuracy: 1e-12)
    }

    func testReferencePair() {
        let foreground = ContrastColor(srgb8: 0xFC, green: 0x41, blue: 0x4A)
        let background = ContrastColor(srgb8: 0x2D, green: 0x2D, blue: 0x31)
        let ratio = foreground.contrastRatio(against: background)
        XCTAssertEqual(ratio, 3.9144254749, accuracy: 1e-6)
        XCTAssertEqual(background.contrastRatio(against: foreground), ratio, accuracy: 1e-9)
    }

    func testPublishedGrayThresholds() {
        let white = ContrastColor.white
        XCTAssertEqual(
            ContrastColor(srgb8: 0x76, green: 0x76, blue: 0x76).contrastRatio(against: white),
            4.5422249596,
            accuracy: 1e-6
        )
        XCTAssertEqual(
            ContrastColor(srgb8: 0x77, green: 0x77, blue: 0x77).contrastRatio(against: white),
            4.4780894536,
            accuracy: 1e-6
        )
        XCTAssertEqual(
            ContrastColor(srgb8: 0x59, green: 0x59, blue: 0x59).contrastRatio(against: white),
            7.0047292080,
            accuracy: 1e-6
        )
    }

    func testHalfBlackOverWhiteQuantizesTo808080() {
        let translucent = ContrastColor(srgb8: 0, green: 0, blue: 0, alpha: 0.5)
        let ratio = translucent.contrastRatio(against: .white)
        let gray = ContrastColor(srgb8: 0x80, green: 0x80, blue: 0x80)
        XCTAssertEqual(ratio, gray.contrastRatio(against: .white), accuracy: 1e-9)
        XCTAssertEqual(ratio, 3.9494396480, accuracy: 1e-6)
        XCTAssertEqual(translucent.composited(over: .white).quantized().hexDigits, "808080")
    }

    func testTranslucentWhiteOverWhiteStaysWhite() {
        let background = ContrastColor(srgb8: 255, green: 255, blue: 255, alpha: 0.5)
        XCTAssertEqual(ContrastColor.black.contrastRatio(against: background), 21, accuracy: 1e-9)
    }

    func testTranslucentBlackBackgroundFlattensOverWhite() {
        let background = ContrastColor(srgb8: 0, green: 0, blue: 0, alpha: 0.5)
        let ratio = ContrastColor.black.contrastRatio(against: background)
        let gray = ContrastColor(srgb8: 0x80, green: 0x80, blue: 0x80)
        XCTAssertEqual(ratio, ContrastColor.black.contrastRatio(against: gray), accuracy: 1e-9)
        XCTAssertEqual(ratio, 5.3172100023, accuracy: 1e-6)
    }

    func testHexRoundTrip() {
        let color = ContrastColor(srgb8: 0x2D, green: 0x2D, blue: 0x31)
        XCTAssertEqual(color.hexDigits, "2D2D31")
        XCTAssertEqual(ContrastColor.parse("#2d2d31")?.hexDigits, "2D2D31")
    }

    func testQuantizeRoundsHalfAwayFromZero() {
        let color = ContrastColor(red: 0.5, green: 0.5, blue: 0.5, alpha: 0.5)
        XCTAssertEqual(color.quantized().hexDigits, "80808080")
    }
}

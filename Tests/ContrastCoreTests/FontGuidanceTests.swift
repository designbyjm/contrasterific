import XCTest
@testable import ContrastCore

final class FontGuidanceTests: XCTestCase {
    func testLargeTextOnlyPair() {
        let ratio = ContrastColor(srgb8: 0xFC, green: 0x41, blue: 0x4A)
            .contrastRatio(against: ContrastColor(srgb8: 0x2D, green: 0x2D, blue: 0x31))
        let guidance = FontGuidance(ratio: ratio)

        XCTAssertEqual(plain(guidance.headline), "Passes AA from 18 pt, or 14 pt bold. Fails AAA.")
        XCTAssertEqual(plain(guidance.rowNote(for: .aaNormal)), "18 pt+ or 14 pt+ bold")
        XCTAssertEqual(plain(guidance.rowNote(for: .aaLarge)), "18 pt+ or 14 pt+ bold")
        XCTAssertEqual(plain(guidance.rowNote(for: .aaaNormal)), "not at any size")
        XCTAssertEqual(plain(guidance.rowNote(for: .aaaLarge)), "not at any size")
        XCTAssertEqual(plain(guidance.rowNote(for: .uiComponent)), "icons, borders, focus rings")
        XCTAssertEqual(
            guidance.prose,
            "Regular text passes AA from 18 pt (24 px) upward, and fails below that. Bold text passes AA from 14 pt (18.67 px) upward, and fails below that. AAA does not pass at any size."
        )
        XCTAssertEqual(guidance.aaRegular.shortLabel, "18 pt · 24 px and up")
        XCTAssertEqual(guidance.aaBold.shortLabel, "14 pt · 18.67 px and up")
        XCTAssertEqual(guidance.aaaRegular, .unreachable)
        XCTAssertEqual(guidance.aaaBold, .unreachable)

        let atRegularFloor = TextSampleCheck(points: 18, weight: .regular, ratio: ratio)
        XCTAssertTrue(atRegularFloor.isLargeText)
        XCTAssertEqual(atRegularFloor.pixels, 24, accuracy: 1e-9)
        XCTAssertEqual(plain(atRegularFloor.caption), "18 pt regular (24 px), large text. Passes AA, fails AAA.")

        let belowRegular = TextSampleCheck(points: 16, weight: .regular, ratio: ratio)
        XCTAssertFalse(belowRegular.isLargeText)
        XCTAssertEqual(plain(belowRegular.caption), "16 pt regular (21.33 px). Fails AA, fails AAA.")

        let atBoldFloor = TextSampleCheck(points: 14, weight: .bold, ratio: ratio)
        XCTAssertTrue(atBoldFloor.isLargeText)
        XCTAssertEqual(plain(atBoldFloor.caption), "14 pt bold (18.67 px), large text. Passes AA, fails AAA.")

        let regular14 = TextSampleCheck(points: 14, weight: .regular, ratio: ratio)
        XCTAssertFalse(regular14.isLargeText)
        XCTAssertEqual(plain(regular14.caption), "14 pt regular (18.67 px). Fails AA, fails AAA.")

        let smallBold = TextSampleCheck(points: 12, weight: .bold, ratio: ratio)
        XCTAssertEqual(plain(smallBold.caption), "12 pt bold (16 px). Fails AA, fails AAA.")

        let semibold = TextSampleCheck(points: 14, weight: .semibold, ratio: ratio)
        XCTAssertFalse(semibold.weight.countsAsBold)
        XCTAssertFalse(semibold.isLargeText)
        XCTAssertEqual(plain(semibold.caption), "14 pt semibold (18.67 px). Fails AA, fails AAA. Semibold counts as regular.")
    }

    func testAAEverywhereAndAAALargeOnly() {
        let ratio = ContrastColor(srgb8: 0x76, green: 0x76, blue: 0x76).contrastRatio(against: .white)
        let guidance = FontGuidance(ratio: ratio)
        XCTAssertEqual(plain(guidance.headline), "Passes AA at every size. AAA from 18 pt, or 14 pt bold.")
        XCTAssertEqual(plain(guidance.rowNote(for: .aaNormal)), "any size")
        XCTAssertEqual(plain(guidance.rowNote(for: .aaaNormal)), "18 pt+ or 14 pt+ bold")
        XCTAssertEqual(plain(guidance.rowNote(for: .uiComponent)), "icons, borders, focus rings")
        XCTAssertEqual(
            guidance.prose,
            "Regular and bold text pass AA at every size. AAA passes from 18 pt (24 px) regular, or 14 pt (18.67 px) bold, upward. Below those sizes, AAA fails."
        )
        XCTAssertEqual(guidance.aaRegular, .anySize)
        XCTAssertEqual(guidance.aaaRegular.shortLabel, "18 pt · 24 px and up")
        XCTAssertEqual(guidance.aaaBold.shortLabel, "14 pt · 18.67 px and up")

        let body = TextSampleCheck(points: 16, weight: .regular, ratio: ratio)
        XCTAssertEqual(plain(body.caption), "16 pt regular (21.33 px). Passes AA, fails AAA.")
        let large = TextSampleCheck(points: 18, weight: .regular, ratio: ratio)
        XCTAssertEqual(plain(large.caption), "18 pt regular (24 px), large text. Passes AA, passes AAA.")
    }

    func testAAAEverywhere() {
        let guidance = FontGuidance(ratio: 21)
        XCTAssertEqual(plain(guidance.headline), "Passes AA and AAA at every size.")
        XCTAssertEqual(guidance.prose, "Regular and bold text pass AA and AAA at every size.")
        XCTAssertEqual(
            plain(TextSampleCheck(points: 12, weight: .regular, ratio: 21).caption),
            "12 pt regular (16 px). Passes AA, passes AAA."
        )
    }

    func testFailsEverySize() {
        let ratio = ContrastColor(srgb8: 0x95, green: 0x95, blue: 0x95).contrastRatio(against: .white)
        let guidance = FontGuidance(ratio: ratio)
        XCTAssertEqual(plain(guidance.headline), "Fails for text at every size.")
        XCTAssertEqual(plain(guidance.rowNote(for: .aaNormal)), "not at any size")
        XCTAssertEqual(plain(guidance.rowNote(for: .aaaLarge)), "not at any size")
        XCTAssertEqual(plain(guidance.rowNote(for: .uiComponent)), "icons, borders, focus rings")
        XCTAssertEqual(
            guidance.prose,
            "Regular and bold text fail AA and AAA at every size. UI components fail too, because the ratio is under 3:1."
        )
        XCTAssertEqual(guidance.rules.count, 4)
        XCTAssertTrue(guidance.rules.allSatisfy { $0.requirement == .unreachable })
    }

    func testJustUnderThreeFailsUIAndText() {
        XCTAssertFalse(WCAG.meets(2.99534614, threshold: WCAG.uiComponent))
        XCTAssertTrue(WCAG.meets(3, threshold: WCAG.uiComponent))
        XCTAssertTrue(WCAG.meets(3.03346983, threshold: WCAG.aaLarge))
    }

    func testNumbersStayWithTheirUnits() {
        let guidance = FontGuidance(ratio: 4.6)
        XCTAssertTrue(guidance.headline.contains("18\u{00A0}pt"))
        XCTAssertTrue(guidance.headline.contains("14\u{00A0}pt\u{00A0}bold."))
        XCTAssertTrue(TextSampleCheck(points: 16, weight: .regular, ratio: 4.6).caption.hasPrefix("16\u{00A0}pt"))
    }

    func testThreeRows() {
        let largeOnly = FontGuidance(ratio: 3.91).rows
        XCTAssertEqual(largeOnly.map(\.title), ["AA text", "AAA text", "UI components"])
        XCTAssertEqual(largeOnly.map(\.threshold), ["4.5:1", "7:1", "3:1"])
        XCTAssertEqual(largeOnly.map(\.status), [.largeOnly, .fail, .pass])

        let aaOnly = FontGuidance(ratio: 5.87).rows
        XCTAssertEqual(aaOnly.map(\.status), [.pass, .largeOnly, .pass])
        XCTAssertEqual(plain(aaOnly[1].note), "18 pt+ or 14 pt+ bold")

        let failing = FontGuidance(ratio: 2.5).rows
        XCTAssertEqual(failing.map(\.status), [.fail, .fail, .fail])
        XCTAssertEqual(RowStatus.largeOnly.label, "Large only")
    }

    private func plain(_ text: String) -> String {
        text.replacingOccurrences(of: "\u{00A0}", with: " ")
    }
}

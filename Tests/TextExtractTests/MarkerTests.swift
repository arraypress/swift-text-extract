//
//  MarkerTests.swift
//  TextExtract
//
//  Text by the literal text around it.
//

import XCTest
@testable import TextExtract

final class BetweenTests: XCTestCase {

    func testBetweenTwoMarkers() {
        XCTAssertEqual(TextExtract.between("<b>", and: "</b>", in: "x<b>hi</b>y"), "hi")
    }

    func testAMissingEndIsNil() {
        XCTAssertNil(TextExtract.between("<b>", and: "</b>", in: "x<b>hi y"), "not the rest of the text")
    }

    func testAMissingStartIsNil() {
        XCTAssertNil(TextExtract.between("<b>", and: "</b>", in: "x hi</b>y"))
    }

    func testTheEndMustComeAfterTheStart() {
        XCTAssertNil(TextExtract.between("[", and: "]", in: "] then ["))
        XCTAssertEqual(TextExtract.between("[", and: "]", in: "] then [a]"), "a")
    }

    func testTheFirstStartAndTheFirstEndAfterIt() {
        XCTAssertEqual(TextExtract.between("<b>", and: "</b>", in: "<b>a</b><b>b</b>"), "a")
        XCTAssertEqual(TextExtract.between("<b>", and: "</b>", in: "<b>a<b>b</b>"), "a<b>b", "the start is not searched for again")
    }

    func testAdjacentMarkersHoldAnEmptyValue() {
        XCTAssertEqual(TextExtract.between("<b>", and: "</b>", in: "<b></b>"), "")
    }

    func testTheSameMarkerTwice() {
        XCTAssertEqual(TextExtract.between("\"", and: "\"", in: #"say "hello" now"#), "hello")
    }

    func testMarkersAreLiteralNotPatterns() {
        XCTAssertEqual(TextExtract.between("(", and: ")", in: "f(x)"), "x")
        XCTAssertEqual(TextExtract.between("$", and: ".", in: "$42.50"), "42")
        XCTAssertEqual(TextExtract.between("[+]", and: "[-]", in: "[+]net[-]"), "net")
    }

    func testAcrossLinesWithoutBeingAsked() {
        XCTAssertEqual(TextExtract.between("<p>", and: "</p>", in: "<p>one\ntwo</p>"), "one\ntwo")
        XCTAssertEqual(TextExtract.between("<p>", and: "</p>", in: "<p>\n  one\n</p>", options: .trimmed), "one")
    }

    func testCaseInsensitiveOnRequest() {
        XCTAssertNil(TextExtract.between("<B>", and: "</B>", in: "<b>hi</b>"))
        XCTAssertEqual(TextExtract.between("<B>", and: "</B>", in: "<b>hi</b>", options: .caseInsensitive), "hi")
    }

    func testAnEmptyMarkerFindsNothing() {
        XCTAssertNil(TextExtract.between("", and: "b", in: "ab"))
        XCTAssertNil(TextExtract.between("a", and: "", in: "ab"))
    }

    func testMarkersMatchByCharacter() {
        XCTAssertEqual(TextExtract.between("caf\u{E9}", and: "lait", in: "cafe\u{301} au lait"), " au ", "precomposed finds decomposed")
        XCTAssertEqual(TextExtract.between("👍", and: "👎", in: "👍yes👎"), "yes")
        XCTAssertEqual(TextExtract.between("👍🏽", and: "!", in: "👍🏽yes!"), "yes")
        XCTAssertNil(TextExtract.between("e", and: "lait", in: "cafe\u{301} au lait"), "the e inside é is not an e on its own")
    }
}

final class AfterAndBeforeTests: XCTestCase {

    func testAfterIsToTheEndOfTheText() {
        XCTAssertEqual(TextExtract.after("Retry-After:", in: "Retry-After: 120"), " 120")
        XCTAssertEqual(TextExtract.after("Retry-After:", in: "Retry-After: 120\nX: 1"), " 120\nX: 1", "not to the end of the line")
    }

    func testBeforeIsFromTheStartOfTheText() {
        XCTAssertEqual(TextExtract.before(" seconds", in: "120 seconds"), "120")
        XCTAssertEqual(TextExtract.before(" seconds", in: "wait\n120 seconds"), "wait\n120")
    }

    func testTheFirstOccurrence() {
        XCTAssertEqual(TextExtract.after(":", in: "a:b:c"), "b:c")
        XCTAssertEqual(TextExtract.before(":", in: "a:b:c"), "a")
    }

    func testAMissingMarkerIsNil() {
        XCTAssertNil(TextExtract.after("Retry-After:", in: "Content-Type: text/plain"))
        XCTAssertNil(TextExtract.before("Retry-After:", in: "Content-Type: text/plain"))
        XCTAssertNil(TextExtract.after("x", in: ""))
    }

    func testAMarkerAtTheEdgeLeavesAnEmptyValue() {
        XCTAssertEqual(TextExtract.after("end", in: "the end"), "")
        XCTAssertEqual(TextExtract.before("the", in: "the end"), "")
    }

    func testTrimmedOnRequest() {
        XCTAssertEqual(TextExtract.after("Retry-After:", in: "Retry-After: 120 \r\n", options: .trimmed), "120")
        XCTAssertEqual(TextExtract.before("|", in: "  42  | rest", options: .trimmed), "42")
    }

    func testCaseInsensitiveOnRequest() {
        XCTAssertNil(TextExtract.after("retry-after:", in: "Retry-After: 120"))
        XCTAssertEqual(TextExtract.after("retry-after:", in: "Retry-After: 120", options: [.caseInsensitive, .trimmed]), "120")
        XCTAssertEqual(TextExtract.before("SECONDS", in: "120 seconds", options: .caseInsensitive), "120 ")
    }

    func testAnEmptyMarkerFindsNothing() {
        XCTAssertNil(TextExtract.after("", in: "text"))
        XCTAssertNil(TextExtract.before("", in: "text"))
    }

    func testMarkersMatchByCharacter() {
        XCTAssertEqual(TextExtract.after("caf\u{E9}", in: "cafe\u{301} au lait"), " au lait")
        XCTAssertEqual(TextExtract.after("👍🏽", in: "👍🏽x"), "x")
        XCTAssertNil(TextExtract.before("\u{1F3FD}", in: "👍🏽x"), "a skin-tone modifier is not a character on its own")
    }

    func testThePatternOptionsHaveNoEffectOnMarkers() {
        XCTAssertEqual(TextExtract.after("a", in: "a.b", options: [.dotMatchesNewlines, .anchorsMatchLines]), ".b")
    }
}

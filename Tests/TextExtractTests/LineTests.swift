//
//  LineTests.swift
//  TextExtract
//
//  One line by number, the way an editor numbers them.
//

import XCTest
@testable import TextExtract

final class LineTests: XCTestCase {

    private let text = "alpha\nbeta\ngamma"

    func testLinesCountFromOne() {
        XCTAssertEqual(TextExtract.line(1, in: text), "alpha")
        XCTAssertEqual(TextExtract.line(2, in: text), "beta")
        XCTAssertEqual(TextExtract.line(3, in: text), "gamma")
    }

    func testLineZeroIsNoLine() {
        XCTAssertNil(TextExtract.line(0, in: text))
    }

    func testNegativeCountsFromTheEnd() {
        XCTAssertEqual(TextExtract.line(-1, in: text), "gamma")
        XCTAssertEqual(TextExtract.line(-3, in: text), "alpha")
    }

    func testPastEitherEndIsNil() {
        XCTAssertNil(TextExtract.line(4, in: text))
        XCTAssertNil(TextExtract.line(-4, in: text))
    }

    func testBlankLinesCount() {
        XCTAssertEqual(TextExtract.line(2, in: "a\n\nb"), "")
        XCTAssertEqual(TextExtract.line(3, in: "a\n\nb"), "b")
        XCTAssertEqual(TextExtract.line(2, in: "a\n   \nb"), "   ", "a line of spaces is a line of spaces")
    }

    func testOneTrailingLineBreakEndsTheLastLine() {
        XCTAssertEqual(TextExtract.line(-1, in: "a\nb\n"), "b")
        XCTAssertNil(TextExtract.line(3, in: "a\nb\n"))
        XCTAssertEqual(TextExtract.line(-1, in: "a\nb\n\n"), "", "two breaks: the second starts a blank line")
        XCTAssertEqual(TextExtract.line(3, in: "a\nb\n\n"), "")
        XCTAssertEqual(TextExtract.line(1, in: "\n"), "", "one break alone is one empty line")
    }

    func testCRLFAndLoneCREndLines() {
        XCTAssertEqual(TextExtract.line(2, in: "a\r\nb\r\nc"), "b", "no CR on the end")
        XCTAssertEqual(TextExtract.line(-1, in: "a\r\nb\r\nc\r\n"), "c")
        XCTAssertEqual(TextExtract.line(2, in: "a\rb\rc"), "b")
        XCTAssertEqual(TextExtract.line(3, in: "a\r\n\r\nc"), "c", "a blank CRLF line is one blank line, not two")
        XCTAssertEqual(TextExtract.line(2, in: "a\r\n\r\nc"), "")
    }

    func testAnEmptyTextHasNoLines() {
        XCTAssertNil(TextExtract.line(1, in: ""))
        XCTAssertNil(TextExtract.line(-1, in: ""))
    }

    func testASingleLineWithNoBreak() {
        XCTAssertEqual(TextExtract.line(1, in: "only"), "only")
        XCTAssertEqual(TextExtract.line(-1, in: "only"), "only")
        XCTAssertNil(TextExtract.line(2, in: "only"))
    }

    func testTrimmedOnRequestOnly() {
        XCTAssertEqual(TextExtract.line(1, in: "  key = value  \nnext"), "  key = value  ")
        XCTAssertEqual(TextExtract.line(1, in: "  key = value  \nnext", options: .trimmed), "key = value")
        XCTAssertEqual(TextExtract.line(1, in: "\t\n", options: .trimmed), "")
    }

    func testUnicodeLines() {
        XCTAssertEqual(TextExtract.line(2, in: "café\n👍🏽\n温度"), "👍🏽")
        XCTAssertEqual(TextExtract.line(-1, in: "café\n👍🏽\n温度"), "温度")
        XCTAssertEqual(TextExtract.line(1, in: "cafe\u{301}\nx"), "cafe\u{301}")
    }
}

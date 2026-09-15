//
//  NumberTests.swift
//  TextExtract
//
//  Numbers as written, and which one an index names.
//

import XCTest
@testable import TextExtract

final class NumberTests: XCTestCase {

    func testAPlainInteger() {
        XCTAssertEqual(TextExtract.number(in: "http_requests_total 1027"), "1027")
        XCTAssertEqual(TextExtract.number(in: "0"), "0")
    }

    func testThousandsSeparatorsStay() {
        XCTAssertEqual(TextExtract.number(in: "Total: 1,234.5 items"), "1,234.5")
        XCTAssertEqual(TextExtract.number(in: "12,345,678.90 USD"), "12,345,678.90")
        XCTAssertEqual(TextExtract.number(in: "$4,250"), "4,250")
    }

    func testAGroupOfOneIsNotAThousandsGroup() {
        XCTAssertEqual(TextExtract.numbers(in: "1,2,3"), ["1", "2", "3"])
        XCTAssertEqual(TextExtract.numbers(in: "12,34"), ["12", "34"])
    }

    func testDecimalsAndExponents() {
        XCTAssertEqual(TextExtract.number(in: "pi is 3.14159"), "3.14159")
        XCTAssertEqual(TextExtract.numbers(in: "2.5e3 and 1e10 and 1E-5 and 6.02E+23"), ["2.5e3", "1e10", "1E-5", "6.02E+23"])
        XCTAssertEqual(TextExtract.numbers(in: "3 eggs"), ["3"], "an e with no digits after it is a letter")
    }

    func testTheMinusStaysAndThePlusDoesNot() {
        XCTAssertEqual(TextExtract.number(in: "delta -3"), "-3")
        XCTAssertEqual(TextExtract.number(in: "-0.5%"), "-0.5")
        XCTAssertEqual(TextExtract.number(in: "+3"), "3")
    }

    func testTheKnownTraps() {
        XCTAssertEqual(TextExtract.numbers(in: "$4,250.00 on 2024-09-15"), ["4,250.00", "2024", "-09", "-15"], "a date is three numbers")
        XCTAssertEqual(TextExtract.numbers(in: "v2.10.3"), ["2.10", "3"], "a version is two")
        XCTAssertEqual(TextExtract.numbers(in: "a1e5f"), ["1e5"], "a hex hash can hold an exponent")
        XCTAssertEqual(TextExtract.number(in: "50%"), "50")
        XCTAssertEqual(TextExtract.number(in: "3rd of 10"), "3")
    }

    func testTheIndexCountsFromZeroAndFromTheEnd() {
        let text = "Report 2026 — price 42, was 40, change 2.5e0"
        XCTAssertEqual(TextExtract.number(in: text), "2026", "the first number is the year in the header")
        XCTAssertEqual(TextExtract.number(in: text, index: 1), "42")
        XCTAssertEqual(TextExtract.number(in: text, index: -1), "2.5e0")
        XCTAssertEqual(TextExtract.number(in: text, index: -2), "40")
        XCTAssertEqual(TextExtract.number(in: text, index: -4), "2026")
    }

    func testAnIndexPastEitherEndIsNil() {
        XCTAssertNil(TextExtract.number(in: "1 2 3", index: 3))
        XCTAssertNil(TextExtract.number(in: "1 2 3", index: -4))
        XCTAssertNil(TextExtract.number(in: "no numbers"))
        XCTAssertNil(TextExtract.number(in: "no numbers", index: -1))
        XCTAssertNil(TextExtract.number(in: ""))
    }

    func testEveryNumber() {
        XCTAssertEqual(TextExtract.numbers(in: "1 then 22 then 333"), ["1", "22", "333"])
        XCTAssertEqual(TextExtract.numbers(in: "none"), [])
        XCTAssertEqual(TextExtract.numbers(in: ""), [])
    }

    func testNumbersAmongUnicode() {
        XCTAssertEqual(TextExtract.numbers(in: "café 42 👍🏽 7 温度 23"), ["42", "7", "23"])
        XCTAssertEqual(TextExtract.number(in: "٤٢ then 42"), "42", "only ASCII digits, since that is what a parser reads")
    }

    func testNumbersAcrossLines() {
        XCTAssertEqual(TextExtract.numbers(in: "a 1\r\nb 2\nc 3\r"), ["1", "2", "3"])
    }

    func testNothingIsTrimmedBecauseNothingNeedsToBe() {
        XCTAssertEqual(TextExtract.number(in: "  42  "), "42")
    }
}

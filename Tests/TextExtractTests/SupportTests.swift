//
//  SupportTests.swift
//  TextExtract
//
//  The pure functions on their own: groups read off a pattern, a text cut into
//  lines, an index resolved, a slice copied out.
//

import XCTest
@testable import TextExtract

final class PatternSyntaxTests: XCTestCase {

    func testPlainGroupsInOrder() {
        XCTAssertEqual(PatternSyntax.captureGroups(in: "(a)(b)"), [nil, nil])
        XCTAssertEqual(PatternSyntax.captureGroups(in: "((a)(b))"), [nil, nil, nil])
        XCTAssertEqual(PatternSyntax.captureGroups(in: "abc"), [])
        XCTAssertEqual(PatternSyntax.captureGroups(in: ""), [])
    }

    func testNamedGroupsInEverySpelling() {
        XCTAssertEqual(PatternSyntax.captureGroups(in: "(?<x>a)(b)"), ["x", nil])
        XCTAssertEqual(PatternSyntax.captureGroups(in: "(?P<name>a)"), ["name"])
        XCTAssertEqual(PatternSyntax.captureGroups(in: "(?'name'a)"), ["name"])
        XCTAssertEqual(PatternSyntax.captureGroups(in: "((a)(?<b>c))"), [nil, nil, "b"])
        XCTAssertEqual(PatternSyntax.captureGroups(in: "(?<_under_score1>a)"), ["_under_score1"])
    }

    func testTheOtherQuestionMarkFormsAreNotGroups() {
        XCTAssertEqual(PatternSyntax.captureGroups(in: "(?:a)(?=b)(?!c)(?<=d)(?<!e)(?i)f(?>g)"), [])
        XCTAssertEqual(PatternSyntax.captureGroups(in: "(?P=name)(?P>name)"), [])
    }

    func testEscapedAndBracketedParensAreText() {
        XCTAssertEqual(PatternSyntax.captureGroups(in: #"\(a\)"#), [])
        XCTAssertEqual(PatternSyntax.captureGroups(in: #"[(]a[)]"#), [])
        XCTAssertEqual(PatternSyntax.captureGroups(in: #"[^(]+"#), [])
        XCTAssertEqual(PatternSyntax.captureGroups(in: #"[]()]"#), [], "a leading ] is a member of the class")
        XCTAssertEqual(PatternSyntax.captureGroups(in: #"[\]()]"#), [], "and so is an escaped one")
        XCTAssertEqual(PatternSyntax.captureGroups(in: #"\Q((\E(a)"#), [nil])
        XCTAssertEqual(PatternSyntax.captureGroups(in: #"\\(a)"#), [nil], "an escaped backslash, then a real group")
    }

    func testTheReadingAgreesWithTheEngineOnAMatch() throws {
        let patterns = [#"(\w+)=(\w+)"#, #"(?<k>\w+)=(?:\w+)"#, #"\(([^)]+)\)"#, #"(a)|(b)"#, #"[(](x)"#]
        let text = "k=v (x) a"
        for pattern in patterns {
            let regex = try Regex(pattern)
            if let match = text.firstMatch(of: regex) {
                XCTAssertEqual(PatternSyntax.captureGroups(in: pattern).count + 1, match.output.count, pattern)
            } else {
                XCTFail("\(pattern) should match the sample")
            }
        }
    }
}

final class LinesTests: XCTestCase {

    func testSplitting() {
        XCTAssertEqual(Lines.split("a\nb\nc").map(String.init), ["a", "b", "c"])
        XCTAssertEqual(Lines.split("a\r\nb\rc\n").map(String.init), ["a", "b", "c"])
        XCTAssertEqual(Lines.split("a\n\nb").map(String.init), ["a", "", "b"])
        XCTAssertEqual(Lines.split("a\n\n").map(String.init), ["a", ""])
        XCTAssertEqual(Lines.split("\n").map(String.init), [""])
        XCTAssertEqual(Lines.split("").map(String.init), [])
        XCTAssertEqual(Lines.split("one").map(String.init), ["one"])
    }

    func testAOneBasedPosition() {
        XCTAssertEqual(Lines.position(1, count: 3), 0)
        XCTAssertEqual(Lines.position(3, count: 3), 2)
        XCTAssertEqual(Lines.position(-1, count: 3), 2)
        XCTAssertEqual(Lines.position(-3, count: 3), 0)
        XCTAssertNil(Lines.position(0, count: 3))
        XCTAssertNil(Lines.position(4, count: 3))
        XCTAssertNil(Lines.position(-4, count: 3))
        XCTAssertNil(Lines.position(1, count: 0))
        XCTAssertNil(Lines.position(-1, count: 0))
    }

    func testOnlyTheThreeBreaksAreBreaks() {
        XCTAssertTrue(Lines.isBreak("\n"))
        XCTAssertTrue(Lines.isBreak("\r"))
        XCTAssertTrue(Lines.isBreak("\r\n"))
        XCTAssertFalse(Lines.isBreak("\u{2028}"), "a line separator in prose is not a line of a file")
        XCTAssertFalse(Lines.isBreak("\u{0C}"))
        XCTAssertFalse(Lines.isBreak(" "))
    }
}

final class NumbersTests: XCTestCase {

    func testThePatternCompiles() {
        XCTAssertNoThrow(try Regex(Numbers.pattern))
    }

    func testAZeroBasedPosition() {
        XCTAssertEqual(Numbers.position(0, count: 3), 0)
        XCTAssertEqual(Numbers.position(2, count: 3), 2)
        XCTAssertEqual(Numbers.position(-1, count: 3), 2)
        XCTAssertEqual(Numbers.position(-3, count: 3), 0)
        XCTAssertNil(Numbers.position(3, count: 3))
        XCTAssertNil(Numbers.position(-4, count: 3))
        XCTAssertNil(Numbers.position(0, count: 0))
    }

    func testSlicesPointIntoTheText() {
        let text = "a 1 b 22"
        let slices = Numbers.all(in: text)
        XCTAssertEqual(slices.map(String.init), ["1", "22"])
        XCTAssertEqual(slices[1].startIndex, text.index(text.startIndex, offsetBy: 6))
    }
}

final class CopyingTests: XCTestCase {

    func testExactUnlessTrimmed() {
        let text = "  x \n"
        XCTAssertEqual(Copying.out(text[...], options: []), "  x \n")
        XCTAssertEqual(Copying.out(text[...], options: .trimmed), "x")
        XCTAssertEqual(Copying.out(text[...], options: [.caseInsensitive, .anchorsMatchLines]), "  x \n", "only trimmed trims")
    }
}

final class OptionsTests: XCTestCase {

    func testOptionsAreDistinctAndCodable() throws {
        let all: TextExtract.Options = [.caseInsensitive, .dotMatchesNewlines, .anchorsMatchLines, .trimmed]
        XCTAssertEqual(all.rawValue, 0b1111)
        XCTAssertEqual(TextExtract.Options().rawValue, 0)
        let data = try JSONEncoder().encode(all)
        XCTAssertEqual(try JSONDecoder().decode(TextExtract.Options.self, from: data), all)
    }
}

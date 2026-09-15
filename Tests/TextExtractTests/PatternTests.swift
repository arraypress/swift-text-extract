//
//  PatternTests.swift
//  TextExtract
//
//  Which group answers, what each option changes, and what is refused.
//

import XCTest
@testable import TextExtract

final class GroupChoiceTests: XCTestCase {

    func testNoGroupsMeansTheWholeMatch() throws {
        XCTAssertEqual(try TextExtract.match(#"\d+"#, in: "build 42 passed"), "42")
        XCTAssertEqual(try TextExtract.match(#"\d+"#, in: "build 42 passed", group: 0), "42")
    }

    func testOneGroupMeansGroupOne() throws {
        XCTAssertEqual(try TextExtract.match(#"build (\d+)"#, in: "build 42 passed"), "42")
        XCTAssertEqual(try TextExtract.match(#"build (\d+)"#, in: "build 42 passed", group: 1), "42")
        XCTAssertEqual(try TextExtract.match(#"build (\d+)"#, in: "build 42 passed", group: 0), "build 42")
    }

    func testAnyGroupByNumber() throws {
        XCTAssertEqual(try TextExtract.match(#"(\w+)=(\w+)"#, in: "mode=fast", group: 2), "fast")
        XCTAssertEqual(try TextExtract.match(#"(\w+)=(\w+)"#, in: "mode=fast"), "mode", "group 1 when not told")
    }

    func testAGroupByName() throws {
        XCTAssertEqual(try TextExtract.match(#"(?<key>\w+)=(?<value>\w+)"#, in: "mode=fast", group: "value"), "fast")
        XCTAssertEqual(try TextExtract.match(#"(?<key>\w+)=(?<value>\w+)"#, in: "mode=fast", group: "key"), "mode")
    }

    func testAGroupThatTookNoPartIsNil() throws {
        XCTAssertNil(try TextExtract.match(#"(a)|(b)"#, in: "b"), "the pattern matched, group 1 did not")
        XCTAssertEqual(try TextExtract.match(#"(a)|(b)"#, in: "b", group: 2), "b")
        XCTAssertEqual(try TextExtract.match(#"(a)|(b)"#, in: "b", group: 0), "b")
    }

    func testAnEmptyCaptureIsEmptyNotNil() throws {
        XCTAssertEqual(try TextExtract.match(#"value=(\d*)"#, in: "value="), "")
    }

    func testTheFirstMatchOnly() throws {
        XCTAssertEqual(try TextExtract.match(#"\d+"#, in: "1 then 2 then 3"), "1")
    }

    func testNothingInNothing() throws {
        XCTAssertNil(try TextExtract.match(#"\d+"#, in: ""))
        XCTAssertNil(try TextExtract.match(#"\d+"#, in: "no digits here"))
    }
}

final class EveryMatchTests: XCTestCase {

    func testEveryMatchInOrder() throws {
        XCTAssertEqual(try TextExtract.matches(#"\d+"#, in: "1 then 22 then 333"), ["1", "22", "333"])
        XCTAssertEqual(try TextExtract.matches(#"(\w+)=(\w+)"#, in: "a=1 b=2", group: 2), ["1", "2"])
        XCTAssertEqual(try TextExtract.matches(#"(?<k>\w+)=(?<v>\w+)"#, in: "a=1 b=2", group: "k"), ["a", "b"])
    }

    func testNoMatchesIsAnEmptyListNotNil() throws {
        XCTAssertEqual(try TextExtract.matches(#"\d+"#, in: "none"), [])
        XCTAssertEqual(try TextExtract.matches(#"\d+"#, in: ""), [])
    }

    func testMatchesTheGroupTookNoPartInAreLeftOut() throws {
        XCTAssertEqual(try TextExtract.matches(#"(a)|(b)"#, in: "abab"), ["a", "a"])
        XCTAssertEqual(try TextExtract.matches(#"(a)|(b)"#, in: "abab", group: 2), ["b", "b"])
    }

    func testEachMatchIsTrimmedOnRequest() throws {
        XCTAssertEqual(try TextExtract.matches(#"<li>([^<]*)</li>"#, in: "<li> a </li><li>b\n</li>", options: .trimmed), ["a", "b"])
        XCTAssertEqual(try TextExtract.matches(#"<li>([^<]*)</li>"#, in: "<li> a </li><li>b\n</li>"), [" a ", "b\n"])
    }
}

final class PatternOptionTests: XCTestCase {

    func testCaseInsensitive() throws {
        XCTAssertNil(try TextExtract.match("operational", in: "All Systems Operational"))
        XCTAssertEqual(try TextExtract.match("operational", in: "All Systems Operational", options: .caseInsensitive), "Operational")
        XCTAssertEqual(try TextExtract.matches("s", in: "Systems", options: .caseInsensitive), ["S", "s", "s"])
    }

    func testDotMatchesNewlines() throws {
        XCTAssertNil(try TextExtract.match(#"<p>(.*)</p>"#, in: "<p>one\ntwo</p>"))
        XCTAssertEqual(try TextExtract.match(#"<p>(.*)</p>"#, in: "<p>one\ntwo</p>", options: .dotMatchesNewlines), "one\ntwo")
    }

    func testAnchorsMatchLines() throws {
        let text = "alpha\nbeta\ngamma"
        XCTAssertNil(try TextExtract.match("^beta$", in: text))
        XCTAssertEqual(try TextExtract.match("^beta$", in: text, options: .anchorsMatchLines), "beta")
        XCTAssertEqual(try TextExtract.matches(#"^(\w)"#, in: text, options: .anchorsMatchLines), ["a", "b", "g"])
    }

    func testAnchorsMatchLinesOnCRLF() throws {
        XCTAssertEqual(try TextExtract.match("^beta$", in: "alpha\r\nbeta\r\ngamma", options: .anchorsMatchLines), "beta", "the $ sits before the CR, not between CR and LF")
    }

    func testOptionsCombine() throws {
        let text = "Status: OK \nstatus: degraded \n"
        XCTAssertEqual(
            try TextExtract.matches(#"^status: (.+)$"#, in: text, options: [.caseInsensitive, .anchorsMatchLines, .trimmed]),
            ["OK", "degraded"]
        )
    }

    func testTrimmedTakesWhitespaceAndLineBreaksOnly() throws {
        XCTAssertEqual(try TextExtract.match(#"=(.*)"#, in: "= \t \"quoted\" \r\n", options: .trimmed), "\"quoted\"")
    }
}

final class PatternRefusalTests: XCTestCase {

    func testAnInvalidPatternCarriesTheEngineReason() {
        XCTAssertThrowsError(try TextExtract.match("(", in: "anything")) { error in
            guard case .invalidPattern(let reason) = error as? TextExtractError else { return XCTFail("\(error)") }
            XCTAssertEqual(reason, "expected ')'")
            XCTAssertEqual(error.localizedDescription, "invalid pattern: expected ')'")
        }
        XCTAssertThrowsError(try TextExtract.matches("[a-", in: "anything")) { error in
            guard case .invalidPattern(let reason) = error as? TextExtractError else { return XCTFail("\(error)") }
            XCTAssertEqual(reason, "expected ']'")
        }
        XCTAssertThrowsError(try TextExtract.match("*a", in: "anything")) { error in
            XCTAssertEqual(error as? TextExtractError, .invalidPattern("quantifier '*' must appear after expression"))
        }
    }

    func testAGroupThePatternDoesNotHave() {
        XCTAssertThrowsError(try TextExtract.match(#"(\d+)"#, in: "42", group: 2)) { error in
            XCTAssertEqual(error as? TextExtractError, .groupOutOfRange(2))
            XCTAssertEqual(error.localizedDescription, "the pattern has no group 2")
        }
        XCTAssertThrowsError(try TextExtract.match(#"\d+"#, in: "42", group: 1)) { error in
            XCTAssertEqual(error as? TextExtractError, .groupOutOfRange(1), "no groups at all")
        }
        XCTAssertThrowsError(try TextExtract.match(#"(\d+)"#, in: "42", group: -1)) { error in
            XCTAssertEqual(error as? TextExtractError, .groupOutOfRange(-1))
        }
        XCTAssertThrowsError(try TextExtract.matches(#"(\d+)"#, in: "42", group: 2)) { error in
            XCTAssertEqual(error as? TextExtractError, .groupOutOfRange(2))
        }
    }

    func testAWrongGroupIsRefusedEvenWhenTheTextDoesNotMatch() {
        XCTAssertThrowsError(try TextExtract.match(#"(\d+)"#, in: "no digits", group: 2)) { error in
            XCTAssertEqual(error as? TextExtractError, .groupOutOfRange(2), "a misconfigured metric should say so on the first poll, not the first hit")
        }
        XCTAssertThrowsError(try TextExtract.match(#"(?<n>\d+)"#, in: "no digits", group: "m")) { error in
            XCTAssertEqual(error as? TextExtractError, .unknownGroup("m"))
        }
    }

    func testANameThePatternDoesNotDeclare() {
        XCTAssertThrowsError(try TextExtract.match(#"(?<status>\w+)"#, in: "ok", group: "state")) { error in
            XCTAssertEqual(error as? TextExtractError, .unknownGroup("state"))
            XCTAssertEqual(error.localizedDescription, "the pattern has no group named state")
        }
        XCTAssertThrowsError(try TextExtract.matches(#"(\w+)"#, in: "ok", group: "any")) { error in
            XCTAssertEqual(error as? TextExtractError, .unknownGroup("any"), "an unnamed group has no name")
        }
    }

    func testNonCapturingAndLookaheadParensAreNotGroups() throws {
        XCTAssertThrowsError(try TextExtract.match(#"(?:a)(?=b)b"#, in: "ab", group: 1)) { error in
            XCTAssertEqual(error as? TextExtractError, .groupOutOfRange(1))
        }
        XCTAssertEqual(try TextExtract.match(#"(?:a)(?=b)b"#, in: "ab"), "ab", "so the whole match is the answer")
        XCTAssertEqual(try TextExtract.match(#"a(?=b)"#, in: "ab"), "a")
    }

    func testLookbehindIsRefusedByTheEngineWithItsReason() {
        // Swift's Regex does not implement lookbehind. A capture group says the same thing: `Total: (\d+)`.
        XCTAssertThrowsError(try TextExtract.match(#"(?<=Total: )\d+"#, in: "Total: 42")) { error in
            XCTAssertEqual(error as? TextExtractError, .invalidPattern("lookbehind is not currently supported"))
        }
        XCTAssertEqual(try TextExtract.match(#"Total: (\d+)"#, in: "Total: 42"), "42")
    }
}

final class PatternUnicodeTests: XCTestCase {

    func testADecomposedAccentIsOneCharacter() throws {
        let decomposed = "cafe\u{301} au lait"
        XCTAssertEqual(try TextExtract.match("caf.", in: decomposed), "cafe\u{301}")
        XCTAssertEqual(try TextExtract.match("caf.", in: decomposed)?.count, 4)
        XCTAssertEqual(try TextExtract.match("caf\u{E9}", in: decomposed), "cafe\u{301}", "the precomposed pattern finds the decomposed text")
        XCTAssertEqual(try TextExtract.match(#"caf. (\w+)"#, in: decomposed), "au")
    }

    func testAnEmojiWithAModifierIsOneCharacter() throws {
        XCTAssertEqual(try TextExtract.match("x(.)y", in: "x\u{1F44D}\u{1F3FD}y"), "\u{1F44D}\u{1F3FD}")
        XCTAssertEqual(try TextExtract.match("x(.)y", in: "x\u{1F44D}\u{1F3FD}y")?.count, 1)
    }

    func testTextAfterEmojiIsFoundWhereItIs() throws {
        XCTAssertEqual(try TextExtract.match(#"(\d+)%"#, in: "🔋👍🏽 87% 🇬🇧"), "87")
        XCTAssertEqual(try TextExtract.match(#"(\d+)"#, in: "温度 23 度"), "23")
        XCTAssertEqual(try TextExtract.match(#"(\S+)$"#, in: "flag 🇬🇧"), "🇬🇧")
    }

    func testCaseFoldingReachesAccents() throws {
        XCTAssertEqual(try TextExtract.match("CAFÉ", in: "café", options: .caseInsensitive), "café")
    }
}

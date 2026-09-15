//
//  Lines.swift
//  TextExtract
//
//  Cutting a text into lines, and naming one of them.
//

import Foundation

/// The line rule, as pure functions.
enum Lines {

    /// Whether a character ends a line: LF, CRLF or a lone CR. CRLF is one
    /// `Character` in Swift, which is what makes this a test on one character.
    static func isBreak(_ character: Character) -> Bool {
        character == "\n" || character == "\r\n" || character == "\r"
    }

    /// The lines of a text, blank ones kept. One trailing line break ends the last
    /// line rather than starting an empty one, because a file that ends in a
    /// newline has not got a blank last line. An empty text has no lines.
    static func split(_ text: String) -> [Substring] {
        guard !text.isEmpty else { return [] }
        var lines = text.split(omittingEmptySubsequences: false, whereSeparator: isBreak)
        if let last = text.last, isBreak(last) { lines.removeLast() }
        return lines
    }

    /// The position a 1-based `index` names in a list of `count` — as an editor
    /// numbers lines — or from the end when negative, `-1` being the last. Nil for
    /// 0 and for anything past either end.
    static func position(_ index: Int, count: Int) -> Int? {
        let position = index > 0 ? index - 1 : count + index
        return (0..<count).contains(position) ? position : nil
    }
}

//
//  Numbers.swift
//  TextExtract
//
//  Where the numbers are in a text, by one rule.
//

import Foundation

/// Finds numbers as they are written, without reading them.
enum Numbers {

    /// The one rule for what a number looks like: an optional minus; digits, either
    /// grouped in threes by commas or not grouped at all; an optional decimal part;
    /// an optional exponent. ASCII digits only, because that is what the caller's
    /// parser reads.
    ///
    /// So `1,234.5`, `-3`, `2.5e3` and `12,345,678.90` are one number each; `1,2,3`
    /// is three, because a group of one is not a thousands group; a date's
    /// `2024-09-15` is three, `2024`, `-09` and `-15`; and a version's `2.10.3` is
    /// two. That is the price of a rule simple enough to state, and why a pattern
    /// exists for the number after a word.
    static let pattern = #"-?(?:[0-9]{1,3}(?:,[0-9]{3})+|[0-9]+)(?:\.[0-9]+)?(?:[eE][-+]?[0-9]+)?"#

    /// Every number in the text, in order, as slices of it.
    static func all(in text: String) -> [Substring] {
        guard let regex = try? Regex(pattern) else { return [] }
        return text.matches(of: regex).map { text[$0.range] }
    }

    /// The position `index` names in a list of `count`: itself from 0, or from the
    /// end when negative, `-1` being the last. Nil when it names nothing.
    static func position(_ index: Int, count: Int) -> Int? {
        let position = index >= 0 ? index : count + index
        return (0..<count).contains(position) ? position : nil
    }
}

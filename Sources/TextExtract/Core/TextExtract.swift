//
//  TextExtract.swift
//  TextExtract
//
//  The namespace: one value out of a plain-text body.
//

import Foundation

/// One value out of plain text — a page that is not JSON, a status line, a
/// number buried in prose — by a pattern, a position or a pair of markers.
///
/// Built for a menu-bar metric that polls a URL and shows one thing from the
/// body, so every function answers with `String?`: the value, or nil when the
/// text does not hold it — never the whole text, because a metric that publishes
/// a whole page as its value has not failed loudly, it has failed quietly and
/// recorded the mess as history. Nothing throws except the pattern functions, and
/// they only for the caller's own mistake: a pattern the engine cannot read, or a
/// group the pattern does not have.
///
/// Results are copied out exactly as they stand, nothing trimmed unless
/// ``Options/trimmed`` says so, and every position counts characters as a person
/// sees them: a decomposed `é` and a skin-toned emoji are one each.
public enum TextExtract {

    // MARK: Patterns

    /// The first match of `pattern` in `text`, or nil when there is none.
    ///
    /// With `group` nil the answer is group 1 when the pattern has a capture group
    /// and the whole match when it has none, so `status: (\w+)` gives the word and
    /// `\d+` gives the digits without being told which. `group: 0` is always the
    /// whole match. A group that took no part in the match — the `(a)` of `(a)|(b)`
    /// when `b` matched — is nil.
    ///
    /// - Throws: ``TextExtractError/invalidPattern(_:)`` with the engine's own
    ///   reason, or ``TextExtractError/groupOutOfRange(_:)`` when the pattern has no
    ///   such group. Both are checked before matching, so a wrong group fails on
    ///   any text rather than only on text that happens to match.
    public static func match(_ pattern: String, in text: String, group: Int? = nil, options: Options = []) throws -> String? {
        try Patterns.first(pattern, in: text, group: group.map(Patterns.Group.index), options: options)
    }

    /// The first match of `pattern` in `text`, taking the group named `name` —
    /// `(?<name>…)` in the pattern — or nil when there is no match.
    ///
    /// - Throws: ``TextExtractError/invalidPattern(_:)``, or
    ///   ``TextExtractError/unknownGroup(_:)`` when the pattern declares no group
    ///   by that name.
    public static func match(_ pattern: String, in text: String, group name: String, options: Options = []) throws -> String? {
        try Patterns.first(pattern, in: text, group: .named(name), options: options)
    }

    /// Every match of `pattern` in `text`, in order; empty when there is none.
    ///
    /// The group is chosen as ``match(_:in:group:options:)`` chooses it. A match in
    /// which the group took no part is left out, so the list holds only values.
    ///
    /// - Throws: As ``match(_:in:group:options:)`` does.
    public static func matches(_ pattern: String, in text: String, group: Int? = nil, options: Options = []) throws -> [String] {
        try Patterns.all(pattern, in: text, group: group.map(Patterns.Group.index), options: options)
    }

    /// Every match of `pattern` in `text`, taking the group named `name`.
    ///
    /// - Throws: ``TextExtractError/invalidPattern(_:)`` or ``TextExtractError/unknownGroup(_:)``.
    public static func matches(_ pattern: String, in text: String, group name: String, options: Options = []) throws -> [String] {
        try Patterns.all(pattern, in: text, group: .named(name), options: options)
    }

    // MARK: Numbers

    /// The number at `index` among those in `text`, as written: `1,234.5` keeps its
    /// separator, `-3` its sign and `2.5e3` its exponent, so the caller's parser
    /// decides what they mean. `index` counts from 0; a negative index counts from
    /// the end, `-1` being the last. Nil when there is no such number.
    ///
    /// A number is an optional minus, digits grouped in threes by commas or not
    /// grouped at all, an optional decimal part and an optional exponent. That makes
    /// `1,2,3` three numbers, a date's `2024-09-15` three (`2024`, `-09`, `-15`) and
    /// a version's `2.10.3` two — which is why ``match(_:in:group:options:)`` exists
    /// for the number after a word.
    public static func number(in text: String, index: Int = 0) -> String? {
        let all = Numbers.all(in: text)
        return Numbers.position(index, count: all.count).map { String(all[$0]) }
    }

    /// Every number in `text`, in order and as written; empty when there is none.
    public static func numbers(in text: String) -> [String] {
        Numbers.all(in: text).map(String.init)
    }

    // MARK: Lines

    /// Line `index` of `text`, counted from 1 as an editor counts; a negative index
    /// counts from the end, `-1` being the last. Blank lines count. LF, CRLF and a
    /// lone CR each end a line, and one trailing line break ends the last line
    /// rather than starting an empty one. Nil for line 0, for a line past either
    /// end, and for an empty text, which has no lines. Only ``Options/trimmed``
    /// applies.
    public static func line(_ index: Int, in text: String, options: Options = []) -> String? {
        let lines = Lines.split(text)
        return Lines.position(index, count: lines.count).map { Copying.out(lines[$0], options: options) }
    }

    // MARK: Markers

    /// The text between the first `start` and the first `end` after it, or nil when
    /// either is missing. Markers are the literal text, not patterns. Empty when
    /// the two are adjacent — `<b></b>` holds an empty value, not no value. An
    /// empty marker finds nothing. Only ``Options/caseInsensitive`` and
    /// ``Options/trimmed`` apply.
    public static func between(_ start: String, and end: String, in text: String, options: Options = []) -> String? {
        Markers.between(start, and: end, in: text, options: options).map { Copying.out($0, options: options) }
    }

    /// Everything after the first `marker`, to the end of the text, or nil when the
    /// marker is missing. `after("Retry-After:")` with ``Options/trimmed`` is the
    /// header's value. Only ``Options/caseInsensitive`` and ``Options/trimmed`` apply.
    public static func after(_ marker: String, in text: String, options: Options = []) -> String? {
        Markers.after(marker, in: text, options: options).map { Copying.out($0, options: options) }
    }

    /// Everything before the first `marker`, from the start of the text, or nil
    /// when the marker is missing. Only ``Options/caseInsensitive`` and
    /// ``Options/trimmed`` apply.
    public static func before(_ marker: String, in text: String, options: Options = []) -> String? {
        Markers.before(marker, in: text, options: options).map { Copying.out($0, options: options) }
    }
}

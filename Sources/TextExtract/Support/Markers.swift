//
//  Markers.swift
//  TextExtract
//
//  Text located by the literal text around it.
//

import Foundation

/// Finds text by literal markers. A marker is the text itself, not a pattern, so
/// `$` and `(` mean `$` and `(`; comparison is by character, so a precomposed `é`
/// finds a decomposed one; and an empty marker finds nothing, since a value with
/// no edge is the whole text, which is never the answer.
enum Markers {

    /// Between the first `start` and the first `end` after it, or nil when either
    /// is missing. An `end` that only appears before `start` is missing.
    static func between(_ start: String, and end: String, in text: String, options: TextExtract.Options) -> Substring? {
        let compare = compareOptions(options)
        guard let opening = text.range(of: start, options: compare),
              let closing = text.range(of: end, options: compare, range: opening.upperBound..<text.endIndex)
        else { return nil }
        return text[opening.upperBound..<closing.lowerBound]
    }

    /// From just past the first `marker` to the end of the text, or nil when it is missing.
    static func after(_ marker: String, in text: String, options: TextExtract.Options) -> Substring? {
        text.range(of: marker, options: compareOptions(options)).map { text[$0.upperBound...] }
    }

    /// From the start of the text to the first `marker`, or nil when it is missing.
    static func before(_ marker: String, in text: String, options: TextExtract.Options) -> Substring? {
        text.range(of: marker, options: compareOptions(options)).map { text[..<$0.lowerBound] }
    }

    /// The only option a literal search understands.
    private static func compareOptions(_ options: TextExtract.Options) -> String.CompareOptions {
        options.contains(.caseInsensitive) ? [.caseInsensitive] : []
    }
}

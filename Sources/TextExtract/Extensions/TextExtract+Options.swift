//
//  TextExtract+Options.swift
//  TextExtract
//
//  What a search may overlook, and whether the answer is trimmed.
//

import Foundation

extension TextExtract {

    /// Switches on a search. Everything is off by default, so a result is exactly
    /// what the text holds and a pattern means what it says.
    public struct Options: OptionSet, Equatable, Hashable, Sendable, Codable {

        public let rawValue: Int

        public init(rawValue: Int) {
            self.rawValue = rawValue
        }

        /// Ignore case: `operational` finds `Operational`. Applies to patterns and
        /// to literal markers alike.
        public static let caseInsensitive = Options(rawValue: 1 << 0)

        /// Let `.` in a pattern match a line break, so one pattern can span lines.
        /// Off, as every engine defaults, because `<p>(.*)</p>` should not swallow
        /// the page. Patterns only.
        public static let dotMatchesNewlines = Options(rawValue: 1 << 1)

        /// Let `^` and `$` match at every line, not only at the ends of the text —
        /// what a Prometheus line or a config key wants. Patterns only.
        public static let anchorsMatchLines = Options(rawValue: 1 << 2)

        /// Trim whitespace and line breaks from both ends of every result. Off, so a
        /// result is the text as it stands; on, because `Retry-After: 120` has a
        /// space after the colon that nobody wants in a menu bar.
        public static let trimmed = Options(rawValue: 1 << 3)
    }
}

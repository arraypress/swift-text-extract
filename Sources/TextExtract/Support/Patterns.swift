//
//  Patterns.swift
//  TextExtract
//
//  Compiling a pattern, choosing the group, and taking the capture out.
//

import Foundation

/// The pattern engine: Swift's own `Regex`, chosen over `NSRegularExpression`
/// because it matches by character as a person sees them — a decomposed `é` and
/// a skin-toned emoji are one `.` each — and because its refusal of a bad pattern
/// says why. It is slower, and a half-megabyte page still answers in a few
/// milliseconds, which a metric polling once a minute does not notice.
enum Patterns {

    /// Which capture a caller asked for.
    enum Group: Equatable {
        case index(Int)
        case named(String)
    }

    /// The pattern compiled with the options applied.
    ///
    /// - Throws: ``TextExtractError/invalidPattern(_:)`` with the engine's reason.
    static func compile(_ pattern: String, options: TextExtract.Options) throws -> Regex<AnyRegexOutput> {
        var regex: Regex<AnyRegexOutput>
        do {
            regex = try Regex(pattern)
        } catch {
            throw TextExtractError.invalidPattern("\(error)")
        }
        if options.contains(.caseInsensitive) { regex = regex.ignoresCase() }
        if options.contains(.dotMatchesNewlines) { regex = regex.dotMatchesNewlines() }
        if options.contains(.anchorsMatchLines) { regex = regex.anchorsMatchLineEndings() }
        return regex
    }

    /// The group a call settles on, checked against the pattern before any matching.
    ///
    /// Nothing asked for means group 1 when the pattern has a group and the whole
    /// match when it has none, so `status: (\w+)` gives the word and `\d+` the
    /// digits without being told which.
    ///
    /// - Throws: ``TextExtractError/groupOutOfRange(_:)`` or
    ///   ``TextExtractError/unknownGroup(_:)``.
    static func resolve(_ group: Group?, in pattern: String) throws -> Group {
        let groups = PatternSyntax.captureGroups(in: pattern)
        switch group {
        case .none:
            return .index(groups.isEmpty ? 0 : 1)
        case .index(let index):
            guard (0...groups.count).contains(index) else { throw TextExtractError.groupOutOfRange(index) }
            return .index(index)
        case .named(let name):
            guard groups.contains(name) else { throw TextExtractError.unknownGroup(name) }
            return .named(name)
        }
    }

    /// What one match holds for the group, or nil when the group took no part in
    /// it — the `(a)` of `(a)|(b)` when `b` matched.
    ///
    /// The engine's own count is the last word: it can disagree with the pattern
    /// reading only on syntax the reader does not know, and a subscript past the
    /// end would trap rather than throw.
    static func capture(_ group: Group, of match: Regex<AnyRegexOutput>.Match) throws -> Substring? {
        switch group {
        case .index(let index):
            guard index < match.output.count else { throw TextExtractError.groupOutOfRange(index) }
            return match.output[index].substring
        case .named(let name):
            return match.output[name]?.substring
        }
    }

    /// The first match's capture, copied out.
    static func first(_ pattern: String, in text: String, group: Group?, options: TextExtract.Options) throws -> String? {
        let regex = try compile(pattern, options: options)
        let chosen = try resolve(group, in: pattern)
        guard let match = text.firstMatch(of: regex) else { return nil }
        return try capture(chosen, of: match).map { Copying.out($0, options: options) }
    }

    /// Every match's capture, in order, leaving out matches the group took no part in.
    static func all(_ pattern: String, in text: String, group: Group?, options: TextExtract.Options) throws -> [String] {
        let regex = try compile(pattern, options: options)
        let chosen = try resolve(group, in: pattern)
        var results: [String] = []
        for match in text.matches(of: regex) {
            if let capture = try capture(chosen, of: match) {
                results.append(Copying.out(capture, options: options))
            }
        }
        return results
    }
}

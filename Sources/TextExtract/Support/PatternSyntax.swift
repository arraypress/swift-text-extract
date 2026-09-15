//
//  PatternSyntax.swift
//  TextExtract
//
//  Reading the groups off a pattern, so a wrong group fails before any text does.
//

import Foundation

/// The capture groups a pattern declares, read from its text.
///
/// The engine does not say how many groups a pattern has until it matches, and
/// cannot tell a named group that is missing from one that took no part. Reading
/// the pattern answers both up front, so `group: 3` on a two-group pattern is
/// refused on any text rather than only on text that happens to match.
enum PatternSyntax {

    /// The groups in the order their `(` appears: the name of a named group, nil
    /// for a plain one. Counted the way the engine counts — `(?:`, lookarounds and
    /// every other `(?` form are not groups; an escaped `(` and a `(` inside `[…]`
    /// or `\Q…\E` are text. Named forms are `(?<name>`, `(?P<name>` and `(?'name'`.
    static func captureGroups(in pattern: String) -> [String?] {
        let characters = Array(pattern)
        let count = characters.count
        var groups: [String?] = []
        var inClass = false
        var i = 0

        while i < count {
            let character = characters[i]

            if character == "\\" {
                if i + 1 < count, characters[i + 1] == "Q" {
                    i += 2
                    while i + 1 < count, !(characters[i] == "\\" && characters[i + 1] == "E") { i += 1 }
                    i += 2
                } else {
                    i += 2
                }
                continue
            }

            if inClass {
                if character == "]" { inClass = false }
                i += 1
                continue
            }

            if character == "[" {
                inClass = true
                i += 1
                if i < count, characters[i] == "^" { i += 1 }
                if i < count, characters[i] == "]" { i += 1 }   // a leading ] is itself, not the close
                continue
            }

            if character == "(" {
                if i + 1 < count, characters[i + 1] == "?" {
                    if let name = groupName(at: i + 2, in: characters) { groups.append(name) }
                } else {
                    groups.append(nil)
                }
            }
            i += 1
        }
        return groups
    }

    /// The name that opens at `start`, just past a `(?`, or nil when what follows is
    /// not a named group: `(?:`, `(?=`, `(?<=`, `(?<!` and the rest.
    private static func groupName(at start: Int, in characters: [Character]) -> String? {
        var i = start
        if i < characters.count, characters[i] == "P" { i += 1 }
        guard i < characters.count, characters[i] == "<" || characters[i] == "'" else { return nil }
        let close: Character = characters[i] == "<" ? ">" : "'"
        i += 1
        guard i < characters.count, characters[i].isLetter || characters[i] == "_" else { return nil }
        var name = ""
        while i < characters.count, characters[i] != close {
            name.append(characters[i])
            i += 1
        }
        return name
    }
}

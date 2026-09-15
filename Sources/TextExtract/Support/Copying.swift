//
//  Copying.swift
//  TextExtract
//
//  The one way a result leaves: as its own String, exact unless asked otherwise.
//

import Foundation

/// Turns a slice of the text into the caller's String.
enum Copying {

    /// The slice as a String of its own, so the caller does not hold the whole
    /// page alive through a Substring; trimmed of whitespace and line breaks at
    /// both ends only when the options say so.
    static func out(_ slice: Substring, options: TextExtract.Options) -> String {
        options.contains(.trimmed) ? slice.trimmingCharacters(in: .whitespacesAndNewlines) : String(slice)
    }
}

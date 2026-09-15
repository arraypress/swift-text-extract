//
//  TextExtractError.swift
//  TextExtract
//

import Foundation

/// What was refused, in words a caller can print unchanged.
///
/// Only the pattern functions throw, and only for the caller's own mistake: a
/// pattern the engine cannot read, or a group the pattern does not have. Text
/// that holds no match is nil, never an error, because a polling metric asks
/// the same question every minute and "nothing yet" is an answer.
public enum TextExtractError: Error, LocalizedError, Equatable, Sendable {

    /// The pattern is not a regular expression the engine can read. Carries the
    /// engine's own reason — `expected ')'` and the like.
    case invalidPattern(String)

    /// The pattern has no capture group with this number. Group 0 is the whole
    /// match; the rest count from 1 in the order their `(` appears.
    case groupOutOfRange(Int)

    /// The pattern declares no `(?<name>…)` group with this name.
    case unknownGroup(String)

    public var errorDescription: String? {
        switch self {
        case .invalidPattern(let reason):
            return "invalid pattern: \(reason)"
        case .groupOutOfRange(let group):
            return "the pattern has no group \(group)"
        case .unknownGroup(let name):
            return "the pattern has no group named \(name)"
        }
    }
}

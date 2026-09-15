# Swift Text Extract

One value out of plain text — a page that is not JSON, a status line, a number buried in prose — by a pattern, a position or a pair of markers, as the value or nothing, on any Apple platform.

```swift
import TextExtract

try TextExtract.match(#"<span class="status">([^<]+)</span>"#, in: page)      // "All Systems Operational"
try TextExtract.match(#"^http_requests_total (\d+)$"#, in: exposition,
                      options: .anchorsMatchLines)                              // "1027"
TextExtract.after("Retry-After:", in: headers, options: .trimmed)              // "120"
TextExtract.number(in: "Total: 1,234.5 items")                                 // "1,234.5" — as written; your parser decides
TextExtract.number(in: "Report 2026 — price 42", index: -1)                    // "42", not the year
TextExtract.line(3, in: exposition)                                            // "http_requests_total 1027"
TextExtract.between("<title>", and: "</title>", in: page)                      // nil when either marker is missing — never the page
```

## Why

This is the sibling of [swift-json-path](https://github.com/arraypress/swift-json-path): that one takes one value out of a JSON body, this one out of everything else, for a menu-bar metric that polls a URL and shows one thing. What it replaces is the way people read a text body by hand, and where that goes wrong:

| Question | The wrong answer, and why it is tempting |
|---|---|
| Which number is the price? | The first number, which is the year in the header — or `1.1` in `HTTP/1.1 429`. `number` takes the Nth or the last, and a pattern takes the one after a word. |
| Is the site up? | `contains("Operational")`, which the footer's "when not operational" also satisfies. A capture group takes the words inside the one span, and nothing else. |
| What does the header say? | Splitting on `:` and taking the second piece, which for `Retry-After: 120` is ` 120` with a space and for `Date: Mon, 15 Sep` is ` Mon`. `after` takes what follows the whole marker, and trims only when told. |
| Line 3 of the body | `split(separator: "\n")[2]`, which drops blank lines and so is not line 3, keeps the `\r` on a Windows file, and counts from 0. Lines here are numbered as an editor numbers them. |
| Nothing matched | The whole body as the value, shown in the menu bar and recorded as history. Here it is nil, so the caller keeps its last good reading. |
| Is `1,234` one number? | Stripping every comma first, which turns `1,2,3` into `123`. Numbers come back as written — `1,234` whole and `1,2,3` as three — and the parser decides. |
| Is `é` one character? | `NSRegularExpression`, whose `.` matches half of a decomposed `é` and never a skin-toned thumbs-up. Matching here is by character as a person sees them. |

## Installation

```swift
.package(url: "https://github.com/arraypress/swift-text-extract.git", from: "1.0.0")
```

Foundation only. No dependencies, every Apple platform, macOS 14+.

## Patterns

```swift
try TextExtract.match(#"build (\d+)"#, in: text)                       // "42" — group 1, without being asked
try TextExtract.match(#"\d+"#, in: text)                                // "42" — no groups, so the whole match
try TextExtract.match(pattern, in: text, group: 0)                     // the whole match, always
try TextExtract.match(#"(?<key>\w+)=(?<value>\w+)"#, in: text, group: "value")
try TextExtract.matches(#"<li>([^<]*)</li>"#, in: html, options: .trimmed)   // every one, in order
```

The engine is Swift's own `Regex`, so the syntax is the usual one — `\d`, `[^<]+`,
`(?<name>…)`, `(?:…)`, lookahead — with one gap: lookbehind is not implemented, and
`(?<=Total: )\d+` is refused in the engine's own words. `Total: (\d+)` says the same
thing. `.` and every position count characters as a person sees them, so a decomposed
`é` is one and so is `👍🏽`.

The group rule: with nothing asked for, group 1 when the pattern has a group and the
whole match when it has none. A group that took no part in the match — the `(a)` of
`(a)|(b)` when `b` matched — is nil from `match` and left out of `matches`. A group
the pattern does not have is refused before any matching, on any text, so a
misconfigured metric says so on its first poll rather than its first hit.

Only the pattern functions throw. `TextExtractError.invalidPattern` carries the
engine's reason (`expected ')'`), `.groupOutOfRange` the number, `.unknownGroup` the
name; each prints as a sentence.

`Options`: `.caseInsensitive`; `.dotMatchesNewlines`, so `<p>(.*)</p>` can span
lines, off by default so it does not swallow the page; `.anchorsMatchLines`, `^` and
`$` at every line, which a Prometheus line wants; `.trimmed`, whitespace and line
breaks off both ends of every result. Everything is off by default, and a result is
exactly what the text holds.

## Numbers

```swift
TextExtract.number(in: "Total: 1,234.5 items")               // "1,234.5"
TextExtract.number(in: "Report 2026 — price 42", index: 1)   // "42"; index -1 is the last
TextExtract.numbers(in: "2.5e3 and -3")                      // ["2.5e3", "-3"]
```

One rule, and it is a regular expression:

```
-?(?:[0-9]{1,3}(?:,[0-9]{3})+|[0-9]+)(?:\.[0-9]+)?(?:[eE][-+]?[0-9]+)?
```

An optional minus; digits, grouped in threes by commas or not grouped at all; an
optional decimal part; an optional exponent. ASCII digits only, because that is what
the parser will read. The number comes back as written — separator, sign and exponent
intact — and the caller's parser decides what it means.

The rule's price, so it does not surprise you: a date's `2024-09-15` is three numbers
(`2024`, `-09`, `-15`), a version's `2.10.3` is two (`2.10`, `3`), `1,2,3` is three,
`HTTP/1.1` holds `1.1`, and a hex hash can hold a `1e5`. When the number you want has
a word before it, a pattern with a group is the surer route.

## Lines

```swift
TextExtract.line(3, in: text)                                 // the third line, as an editor counts
TextExtract.line(-1, in: text)                                // the last
TextExtract.line(1, in: "  key = 1  \n…", options: .trimmed)  // "key = 1"
```

LF, CRLF and a lone CR each end a line, and nothing of them is left on it. Blank lines
count. One trailing line break ends the last line rather than starting an empty one,
so `a\nb\n` has two lines and `a\nb\n\n` has three. Line 0, a line past either end, and
an empty text are nil.

## Markers

```swift
TextExtract.between("<title>", and: "</title>", in: page)
TextExtract.after("Retry-After:", in: headers, options: .trimmed)     // "120"
TextExtract.before(" seconds", in: "120 seconds")                    // "120"
```

Markers are the literal text — `(` is `(`, `$` is `$` — matched by character, so a
precomposed `é` finds a decomposed one and `.caseInsensitive` folds accents too.
`between` takes the first `start` and the first `end` after it, and is nil when either
is missing; an `end` that only appears before the `start` is missing. Adjacent markers
hold an empty value, which is a value: `<b></b>` is `""`, not nil. An empty marker
finds nothing. `after` runs to the end of the text and `before` from its start, not
to the line. Only `.caseInsensitive` and `.trimmed` apply.

## Tested

101 tests, fixed strings with one right answer each: a status page's span by group,
by name and by markers; a Prometheus exposition with its comment lines and labelled
series; a CRLF header block; every group rule, including the group that took no part;
each option on and off, together, and on CRLF; every refusal with its message, on
text that matches and text that does not; numbers with separators, decimals,
exponents and signs, and the date, version, hash and `HTTP/1.1` traps pinned as they
are; lines from both ends across all three line endings; a decomposed `é`, a
skin-toned emoji, a flag and CJK through every route; the pattern reader against the
engine's own group count.

## Licence

MIT.

//
//  TextExtractTests.swift
//  TextExtract
//
//  The three bodies this was built for: a status page, a metrics line, a header.
//

import XCTest
@testable import TextExtract

final class StatusPageTests: XCTestCase {

    private let page = """
    <div class="page-status status-none">
      <span class="status">All Systems Operational</span>
      <span class="last-updated-stamp">Uptime over the past 90 days.</span>
    </div>
    """

    func testTheCaptureGroupIsTheAnswerWithoutBeingAskedFor() throws {
        XCTAssertEqual(try TextExtract.match(#"<span class="status">([^<]+)</span>"#, in: page), "All Systems Operational")
    }

    func testGroupZeroIsTheWholeSpan() throws {
        XCTAssertEqual(
            try TextExtract.match(#"<span class="status">([^<]+)</span>"#, in: page, group: 0),
            #"<span class="status">All Systems Operational</span>"#
        )
    }

    func testANamedGroupReadsTheSame() throws {
        XCTAssertEqual(try TextExtract.match(#"<span class="status">(?<status>[^<]+)</span>"#, in: page, group: "status"), "All Systems Operational")
    }

    func testAPageWithoutTheSpanIsNothingNotThePage() throws {
        XCTAssertNil(try TextExtract.match(#"<span class="status">([^<]+)</span>"#, in: "<html><body>Maintenance</body></html>"))
    }

    func testTheSpanSplitOverLinesIsTrimmedOnRequest() throws {
        let wrapped = "<span class=\"status\">\n    All Systems Operational\n  </span>"
        XCTAssertEqual(try TextExtract.match(#"<span class="status">([^<]+)</span>"#, in: wrapped), "\n    All Systems Operational\n  ")
        XCTAssertEqual(try TextExtract.match(#"<span class="status">([^<]+)</span>"#, in: wrapped, options: .trimmed), "All Systems Operational")
    }

    func testTheSameValueByMarkers() {
        XCTAssertEqual(TextExtract.between(#"<span class="status">"#, and: "</span>", in: page), "All Systems Operational")
    }
}

final class PrometheusTests: XCTestCase {

    private let exposition = """
    # HELP http_requests_total The total number of HTTP requests.
    # TYPE http_requests_total counter
    http_requests_total 1027
    http_requests_total{method="post",code="400"} 3
    process_start_time_seconds 1.7e9
    """

    func testTheBareSeriesByAnchoredPattern() throws {
        XCTAssertEqual(try TextExtract.match(#"^http_requests_total (\d+)$"#, in: exposition, options: .anchorsMatchLines), "1027")
    }

    func testWithoutLineAnchorsTheCaretMeansTheStartOfTheText() throws {
        XCTAssertNil(try TextExtract.match(#"^http_requests_total (\d+)$"#, in: exposition), "line 1 is a comment")
    }

    func testTheLabelledSeriesIsNotTheBareOne() throws {
        XCTAssertEqual(try TextExtract.match(#"^http_requests_total\{[^}]*code="400"[^}]*\} (\d+)$"#, in: exposition, options: .anchorsMatchLines), "3")
    }

    func testTheValueOffOneLine() {
        XCTAssertEqual(TextExtract.number(in: "http_requests_total 1027"), "1027")
        XCTAssertEqual(TextExtract.line(3, in: exposition).flatMap { TextExtract.number(in: $0) }, "1027")
    }

    func testAnExponentIsKeptAsWritten() throws {
        XCTAssertEqual(try TextExtract.match(#"^process_start_time_seconds (\S+)$"#, in: exposition, options: .anchorsMatchLines), "1.7e9")
        XCTAssertEqual(TextExtract.number(in: exposition, index: -1), "1.7e9")
    }
}

final class HeaderLineTests: XCTestCase {

    private let headers = "HTTP/1.1 429 Too Many Requests\r\nRetry-After: 120\r\nContent-Type: text/plain\r\n\r\n"

    func testTheValueAfterTheHeaderName() {
        XCTAssertEqual(TextExtract.after("Retry-After:", in: "Retry-After: 120"), " 120", "exact, space and all")
        XCTAssertEqual(TextExtract.after("Retry-After:", in: "Retry-After: 120", options: .trimmed), "120")
    }

    func testTheValueOutOfAWholeHeaderBlock() throws {
        XCTAssertEqual(try TextExtract.match(#"^Retry-After:\s*(\d+)\s*$"#, in: headers, options: .anchorsMatchLines), "120")
        XCTAssertEqual(TextExtract.between("Retry-After:", and: "\r\n", in: headers, options: .trimmed), "120")
        XCTAssertEqual(TextExtract.line(2, in: headers, options: .trimmed), "Retry-After: 120")
    }

    func testHeaderNamesAreNotCaseSensitiveWhenAsked() throws {
        XCTAssertNil(TextExtract.after("retry-after:", in: headers))
        XCTAssertEqual(TextExtract.after("retry-after:", in: headers, options: [.caseInsensitive, .trimmed]), "120\r\nContent-Type: text/plain")
        XCTAssertEqual(try TextExtract.match(#"retry-after:\s*(\d+)"#, in: headers, options: .caseInsensitive), "120")
    }

    func testTheStatusCodeIsTheSecondNumberBecauseTheVersionIsTheFirst() {
        XCTAssertEqual(TextExtract.numbers(in: headers), ["1.1", "429", "120"])
        XCTAssertEqual(TextExtract.number(in: headers), "1.1", "the trap: HTTP/1.1 comes first")
        XCTAssertEqual(TextExtract.number(in: headers, index: 1), "429")
    }
}

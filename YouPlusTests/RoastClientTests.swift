import XCTest
@testable import YouPlus

final class RoastClientTests: XCTestCase {

    override func tearDown() {
        MockURLProtocol.clear()
        super.tearDown()
    }

    private func input() -> RoastPrompt.Input {
        RoastPrompt.Input(
            level: .spicy, regionCode: "en_GB",
            tonightDid: 3, tonightDue: 5,
            habits: [.init(name: "Walk", did14: 12, due14: 14)]
        )
    }

    private func replyJSON() -> String {
        """
        {
          "headline": "Mid, but rising.",
          "roast": "Walk: 12 of 14. Receipts don't lie.",
          "gifQuery": "walking fast",
          "projection": "Walk is on track for 31 May.",
          "morning": "4 on today.",
          "evening": "Check-in's open. 5 questions."
        }
        """
    }

    private func anthropicBody(withText text: String) -> Data {
        let payload: [String: Any] = [
            "content": [["type": "text", "text": text]],
            "stop_reason": "end_turn"
        ]
        return try! JSONSerialization.data(withJSONObject: payload)
    }

    // MARK: - happy path

    func testSuccessfulFetchParsesAnthropicReply() async {
        MockURLProtocol.setHandler { request in
            XCTAssertEqual(request.httpMethod, "POST")
            XCTAssertEqual(request.value(forHTTPHeaderField: "x-api-key"), "key-abc")
            XCTAssertEqual(request.value(forHTTPHeaderField: "anthropic-version"), "2023-06-01")
            let response = HTTPURLResponse(
                url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil
            )!
            return (response, self.anthropicBody(withText: self.replyJSON()))
        }

        let client = RoastClient(
            session: MockURLProtocol.makeSession(),
            apiKey: { "key-abc" }
        )
        let result = await client.fetch(input: input())
        switch result {
        case .success(let reply):
            XCTAssertEqual(reply.headline, "Mid, but rising.")
            XCTAssertEqual(reply.morning, "4 on today.")
        case .failure(let error):
            XCTFail("Expected success, got \(error)")
        }
    }

    func testRequestBodyCarriesModelAndSystemPrompt() async {
        let expectation = self.expectation(description: "handler called")
        MockURLProtocol.setHandler { request in
            defer { expectation.fulfill() }
            guard let body = request.httpBodyStream.flatMap(Self.readStream(_:))
                    ?? request.httpBody else {
                XCTFail("Request has no body")
                return (HTTPURLResponse(url: request.url!, statusCode: 500, httpVersion: nil, headerFields: nil)!, Data())
            }
            let object = try XCTUnwrap(
                JSONSerialization.jsonObject(with: body) as? [String: Any]
            )
            XCTAssertEqual(object["model"] as? String, "claude-haiku-5-5")
            let system = object["system"] as? String ?? ""
            XCTAssertTrue(system.contains("Roast the habit and the numbers"))
            let response = HTTPURLResponse(
                url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil
            )!
            return (response, self.anthropicBody(withText: self.replyJSON()))
        }

        let client = RoastClient(
            session: MockURLProtocol.makeSession(),
            apiKey: { "k" }
        )
        _ = await client.fetch(input: input())
        await fulfillment(of: [expectation], timeout: 2)
    }

    // MARK: - failure modes (fall back to RoastLines)

    func testMissingKeyReturnsMissingKeyFailure() async {
        let client = RoastClient(
            session: MockURLProtocol.makeSession(),
            apiKey: { nil }
        )
        let result = await client.fetch(input: input())
        XCTAssertEqual(result, .failure(.missingKey))
    }

    func testEmptyKeyReturnsMissingKeyFailure() async {
        let client = RoastClient(
            session: MockURLProtocol.makeSession(),
            apiKey: { "" }
        )
        let result = await client.fetch(input: input())
        XCTAssertEqual(result, .failure(.missingKey))
    }

    func testFiveHundredReturnsHTTPFailure() async {
        MockURLProtocol.setHandler { request in
            let response = HTTPURLResponse(
                url: request.url!, statusCode: 500, httpVersion: nil, headerFields: nil
            )!
            return (response, Data())
        }
        let client = RoastClient(
            session: MockURLProtocol.makeSession(),
            apiKey: { "k" }
        )
        let result = await client.fetch(input: input())
        XCTAssertEqual(result, .failure(.http(500)))
    }

    func testMalformedJSONCarriesRawSnippet() async {
        MockURLProtocol.setHandler { request in
            let response = HTTPURLResponse(
                url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil
            )!
            return (response, self.anthropicBody(withText: "not json at all"))
        }
        let client = RoastClient(
            session: MockURLProtocol.makeSession(),
            apiKey: { "k" }
        )
        let result = await client.fetch(input: input())
        if case .failure(.malformedReply(let snippet)) = result {
            XCTAssertEqual(snippet, "not json at all")
        } else {
            XCTFail("Expected .malformedReply, got \(result)")
        }
    }

    func testJSONWrappedInCodeFencesStillParses() async {
        // Claude sometimes wraps its reply in ```json … ```; we must still
        // parse the first balanced object.
        let fenced = """
        Sure, here you go:
        ```json
        \(replyJSON())
        ```
        """
        MockURLProtocol.setHandler { request in
            let response = HTTPURLResponse(
                url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil
            )!
            return (response, self.anthropicBody(withText: fenced))
        }
        let client = RoastClient(
            session: MockURLProtocol.makeSession(),
            apiKey: { "k" }
        )
        let result = await client.fetch(input: input())
        if case .success(let reply) = result {
            XCTAssertEqual(reply.headline, "Mid, but rising.")
        } else {
            XCTFail("Expected success for code-fenced JSON, got \(result)")
        }
    }

    func testStrayTrailingBraceDoesNotBreakParsing() async {
        // The old slicer used lastIndex(of: "}"), which would grab the "}"
        // in commentary after the JSON. The new balanced scan must ignore it.
        let trailing = """
        \(replyJSON())

        Hope that helps!}
        """
        MockURLProtocol.setHandler { request in
            let response = HTTPURLResponse(
                url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil
            )!
            return (response, self.anthropicBody(withText: trailing))
        }
        let client = RoastClient(
            session: MockURLProtocol.makeSession(),
            apiKey: { "k" }
        )
        let result = await client.fetch(input: input())
        if case .success(let reply) = result {
            XCTAssertEqual(reply.gifQuery, "walking fast")
        } else {
            XCTFail("Expected success despite trailing brace, got \(result)")
        }
    }

    func testTransportErrorIsReportedAsTransport() async {
        MockURLProtocol.setHandler { _ in
            throw URLError(.notConnectedToInternet)
        }
        let client = RoastClient(
            session: MockURLProtocol.makeSession(),
            apiKey: { "k" }
        )
        let result = await client.fetch(input: input())
        if case .failure(.transport) = result {
            // ok
        } else {
            XCTFail("Expected .transport failure, got \(result)")
        }
    }

    // MARK: - test connection ping

    func testTestConnectionReturnsFalseWithoutKey() async {
        let client = RoastClient(
            session: MockURLProtocol.makeSession(),
            apiKey: { nil }
        )
        let ok = await client.testConnection()
        XCTAssertFalse(ok)
    }

    func testTestConnectionTrueOn2xx() async {
        MockURLProtocol.setHandler { request in
            let response = HTTPURLResponse(
                url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil
            )!
            return (response, self.anthropicBody(withText: "ok"))
        }
        let client = RoastClient(
            session: MockURLProtocol.makeSession(),
            apiKey: { "k" }
        )
        let ok = await client.testConnection()
        XCTAssertTrue(ok)
    }

    func testTestConnectionFalseOn401() async {
        MockURLProtocol.setHandler { request in
            let response = HTTPURLResponse(
                url: request.url!, statusCode: 401, httpVersion: nil, headerFields: nil
            )!
            return (response, Data())
        }
        let client = RoastClient(
            session: MockURLProtocol.makeSession(),
            apiKey: { "k" }
        )
        let ok = await client.testConnection()
        XCTAssertFalse(ok)
    }

    // MARK: - stream reader

    private static func readStream(_ stream: InputStream) -> Data {
        stream.open()
        defer { stream.close() }
        var data = Data()
        let buffer = UnsafeMutablePointer<UInt8>.allocate(capacity: 1024)
        defer { buffer.deallocate() }
        while stream.hasBytesAvailable {
            let n = stream.read(buffer, maxLength: 1024)
            if n <= 0 { break }
            data.append(buffer, count: n)
        }
        return data
    }
}

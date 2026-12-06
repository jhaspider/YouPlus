import XCTest
@testable import YouPlus

final class GifClientTests: XCTestCase {

    override func tearDown() {
        MockURLProtocol.clear()
        super.tearDown()
    }

    private func body(withResults results: [[String: Any]]) -> Data {
        let payload: [String: Any] = [
            "data": results,
            "pagination": ["count": results.count, "total_count": results.count]
        ]
        return try! JSONSerialization.data(withJSONObject: payload)
    }

    private func sampleResult() -> [String: Any] {
        [
            "url": "https://giphy.com/gifs/sample",
            "images": [
                "fixed_height": ["url": "https://media.giphy.com/sample.gif"],
                "fixed_height_still": ["url": "https://media.giphy.com/sample.jpg"]
            ]
        ]
    }

    // MARK: - happy path

    func testSearchReturnsFirstAnimatedAndStillURLs() async {
        MockURLProtocol.setHandler { request in
            XCTAssertEqual(request.httpMethod, "GET")
            let query = request.url?.query ?? ""
            XCTAssertTrue(query.contains("rating=g"), "Only G-rated GIFs allowed (SPEC §8)")
            XCTAssertTrue(query.contains("limit=1"))
            XCTAssertTrue(query.contains("api_key=k-abc"))
            let response = HTTPURLResponse(
                url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil
            )!
            return (response, self.body(withResults: [self.sampleResult()]))
        }

        let client = GifClient(
            session: MockURLProtocol.makeSession(),
            apiKey: { "k-abc" }
        )
        let result = await client.search(query: "walking fast")
        switch result {
        case .success(let gif):
            XCTAssertEqual(gif.animatedURL.absoluteString, "https://media.giphy.com/sample.gif")
            XCTAssertEqual(gif.stillURL.absoluteString, "https://media.giphy.com/sample.jpg")
            XCTAssertEqual(gif.sourceURL.absoluteString, "https://giphy.com/gifs/sample")
            XCTAssertEqual(gif.attribution, "Powered by GIPHY")
        case .failure(let error):
            XCTFail("Expected success, got \(error)")
        }
    }

    func testQueryIsURLEncoded() async {
        let expectation = self.expectation(description: "handler called")
        MockURLProtocol.setHandler { request in
            defer { expectation.fulfill() }
            let query = request.url?.query ?? ""
            XCTAssertTrue(query.contains("q=slow%20motion%20water"))
            return (HTTPURLResponse(url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!,
                    self.body(withResults: [self.sampleResult()]))
        }
        let client = GifClient(
            session: MockURLProtocol.makeSession(),
            apiKey: { "k" }
        )
        _ = await client.search(query: "slow motion water")
        await fulfillment(of: [expectation], timeout: 2)
    }

    // MARK: - failures

    func testMissingKeyReturnsMissingKey() async {
        let client = GifClient(
            session: MockURLProtocol.makeSession(),
            apiKey: { nil }
        )
        let result = await client.search(query: "walking")
        XCTAssertEqual(result, .failure(.missingKey))
    }

    func testEmptyQueryReturnsNoResult() async {
        let client = GifClient(
            session: MockURLProtocol.makeSession(),
            apiKey: { "k" }
        )
        let result = await client.search(query: "   ")
        XCTAssertEqual(result, .failure(.noResult))
    }

    func testEmptyResultsReturnsNoResult() async {
        MockURLProtocol.setHandler { request in
            let response = HTTPURLResponse(
                url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil
            )!
            return (response, self.body(withResults: []))
        }
        let client = GifClient(
            session: MockURLProtocol.makeSession(),
            apiKey: { "k" }
        )
        let result = await client.search(query: "nothing")
        XCTAssertEqual(result, .failure(.noResult))
    }

    func testMissingDataKeyIsMalformed() async {
        MockURLProtocol.setHandler { request in
            let response = HTTPURLResponse(
                url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil
            )!
            let garbage = try! JSONSerialization.data(withJSONObject: ["other": 1])
            return (response, garbage)
        }
        let client = GifClient(
            session: MockURLProtocol.makeSession(),
            apiKey: { "k" }
        )
        let result = await client.search(query: "x")
        XCTAssertEqual(result, .failure(.malformedReply))
    }

    func testFiveHundredReturnsHTTPFailure() async {
        MockURLProtocol.setHandler { request in
            let response = HTTPURLResponse(
                url: request.url!, statusCode: 500, httpVersion: nil, headerFields: nil
            )!
            return (response, Data())
        }
        let client = GifClient(
            session: MockURLProtocol.makeSession(),
            apiKey: { "k" }
        )
        let result = await client.search(query: "x")
        XCTAssertEqual(result, .failure(.http(500)))
    }

    func testTransportErrorReportsTransport() async {
        MockURLProtocol.setHandler { _ in
            throw URLError(.notConnectedToInternet)
        }
        let client = GifClient(
            session: MockURLProtocol.makeSession(),
            apiKey: { "k" }
        )
        let result = await client.search(query: "x")
        if case .failure(.transport) = result {
            // ok
        } else {
            XCTFail("Expected .transport failure, got \(result)")
        }
    }
}

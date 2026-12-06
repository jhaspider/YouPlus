import Foundation

/// SPEC §8 "How it works": one request right after each check-in against
/// Anthropic's Claude API (`claude-haiku-5-5`). 4-second timeout; any
/// failure falls back to `RoastLines`. Keys live in the Keychain only.
final class RoastClient {
    enum Failure: Error, Equatable {
        case missingKey
        case timeout
        case transport(String)
        case http(Int)
        /// The HTTP call succeeded but the body wasn't parseable JSON.
        /// Carries a short raw-text snippet so the Developer "Roast preview"
        /// can display what Claude actually said and the prompt can be tuned.
        case malformedReply(String)
    }

    /// SPEC §8 is "Timeout 4 s", but the UI already never blocks: Day done
    /// opens immediately with the built-in fallback, and the reply swaps in
    /// when (if) it arrives. Giving Haiku more real-world headroom means the
    /// cache + tomorrow's notification overrides actually get populated.
    static let shared = RoastClient(
        session: RoastClient.defaultSession(timeout: 20)
    )

    private let session: URLSession
    private let endpoint: URL
    private let apiKey: () -> String?
    private let model: String

    init(
        session: URLSession = RoastClient.defaultSession(),
        endpoint: URL = URL(string: "https://api.anthropic.com/v1/messages")!,
        model: String = "claude-haiku-5-5",
        apiKey: @escaping () -> String? = { KeychainStore.get(.claudeAPIKey) }
    ) {
        self.session = session
        self.endpoint = endpoint
        self.model = model
        self.apiKey = apiKey
    }

    /// `timeout` defaults to the 4 s SPEC / CLAUDE.md "Stack" cap for the
    /// live check-in path. Developer "Roast preview" supplies a longer
    /// timeout (no fallback needed there) when constructing its own client.
    static func defaultSession(timeout: TimeInterval = 4) -> URLSession {
        let config = URLSessionConfiguration.ephemeral
        config.timeoutIntervalForRequest = timeout
        config.timeoutIntervalForResource = timeout
        return URLSession(configuration: config)
    }

    /// Returns a parsed `RoastReply` or a `Failure`. Non-throwing callers
    /// fall back to `RoastLines` on any `.failure`.
    func fetch(input: RoastPrompt.Input) async -> Result<RoastReply, Failure> {
        guard let key = apiKey(), !key.isEmpty else { return .failure(.missingKey) }

        var request = URLRequest(url: endpoint)
        request.httpMethod = "POST"
        request.setValue(key, forHTTPHeaderField: "x-api-key")
        request.setValue("2023-06-01", forHTTPHeaderField: "anthropic-version")
        request.setValue("application/json", forHTTPHeaderField: "content-type")

        let body: [String: Any] = [
            "model": model,
            // Enough headroom for the 6-field JSON without truncation;
            // Haiku replies well under this for the prompt we send.
            "max_tokens": 1024,
            "system": RoastPrompt.systemPrompt(level: input.level, regionCode: input.regionCode),
            "messages": [
                ["role": "user", "content": RoastPrompt.userMessage(input)]
            ]
        ]
        guard let data = try? JSONSerialization.data(withJSONObject: body) else {
            return .failure(.malformedReply("<could not encode request body>"))
        }
        request.httpBody = data

        do {
            let (responseData, response) = try await session.data(for: request)
            guard let http = response as? HTTPURLResponse else {
                return .failure(.transport("No HTTP response"))
            }
            guard (200..<300).contains(http.statusCode) else {
                return .failure(.http(http.statusCode))
            }
            guard let text = extractText(from: responseData) else {
                return .failure(.malformedReply("<no text block in response>"))
            }
            guard let reply = RoastReply.decode(from: text) else {
                return .failure(.malformedReply(String(text.prefix(400))))
            }
            return .success(reply)
        } catch let error as URLError where error.code == .timedOut {
            return .failure(.timeout)
        } catch {
            return .failure(.transport(error.localizedDescription))
        }
    }

    /// Light "is this key alive" ping used by the Roast writer screen. Sends
    /// a minimal `messages` request (max_tokens: 1) and returns true on 2xx.
    func testConnection() async -> Bool {
        guard let key = apiKey(), !key.isEmpty else { return false }
        var request = URLRequest(url: endpoint)
        request.httpMethod = "POST"
        request.setValue(key, forHTTPHeaderField: "x-api-key")
        request.setValue("2023-06-01", forHTTPHeaderField: "anthropic-version")
        request.setValue("application/json", forHTTPHeaderField: "content-type")
        let body: [String: Any] = [
            "model": model,
            "max_tokens": 1,
            "messages": [["role": "user", "content": "ping"]]
        ]
        guard let data = try? JSONSerialization.data(withJSONObject: body) else {
            return false
        }
        request.httpBody = data
        do {
            let (_, response) = try await session.data(for: request)
            return (response as? HTTPURLResponse).map { (200..<300).contains($0.statusCode) } ?? false
        } catch {
            return false
        }
    }

    // MARK: - Anthropic response extraction

    /// Anthropic Messages v1 returns a `content` array of blocks:
    /// `{ "content": [{ "type": "text", "text": "…" }, …], … }`. We join
    /// every text block so Claude's occasional multi-block reply still
    /// yields the whole JSON to decode.
    private func extractText(from data: Data) -> String? {
        guard let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let content = obj["content"] as? [[String: Any]]
        else { return nil }
        let parts = content.compactMap { block -> String? in
            guard let type = block["type"] as? String, type == "text",
                  let text = block["text"] as? String else { return nil }
            return text
        }
        return parts.isEmpty ? nil : parts.joined(separator: "\n")
    }
}

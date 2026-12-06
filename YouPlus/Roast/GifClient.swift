import Foundation

/// SPEC §8: search a GIF service (GIPHY) with the reply's `gifQuery`,
/// rating G only, show the required attribution. Reduce Motion → show the
/// first-frame still; GIFs off → caller skips entirely.
struct GifResult: Equatable, Sendable {
    /// Animated image (GIPHY fixed-height GIF URL).
    let animatedURL: URL
    /// First-frame still — used when Reduce Motion is on.
    let stillURL: URL
    /// Link back to the GIF on giphy.com (required attribution).
    let sourceURL: URL
    /// Required visible attribution string.
    let attribution: String
}

final class GifClient {
    enum Failure: Error, Equatable {
        case missingKey
        case timeout
        case transport(String)
        case http(Int)
        case noResult
        case malformedReply
    }

    static let shared = GifClient()

    private let session: URLSession
    private let endpoint: URL
    private let apiKey: () -> String?

    init(
        session: URLSession = GifClient.defaultSession(),
        endpoint: URL = URL(string: "https://api.giphy.com/v1/gifs/search")!,
        apiKey: @escaping () -> String? = { KeychainStore.get(.giphyAPIKey) }
    ) {
        self.session = session
        self.endpoint = endpoint
        self.apiKey = apiKey
    }

    static func defaultSession() -> URLSession {
        let config = URLSessionConfiguration.ephemeral
        config.timeoutIntervalForRequest = 4
        config.timeoutIntervalForResource = 4
        return URLSession(configuration: config)
    }

    /// Fetch the top G-rated GIF for `query`. Caller adds the attribution to
    /// the Day done card (SPEC §8 GIPHY TOS).
    func search(query: String) async -> Result<GifResult, Failure> {
        guard let key = apiKey(), !key.isEmpty else { return .failure(.missingKey) }
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return .failure(.noResult) }

        var components = URLComponents(url: endpoint, resolvingAgainstBaseURL: false)!
        components.queryItems = [
            URLQueryItem(name: "api_key", value: key),
            URLQueryItem(name: "q", value: trimmed),
            URLQueryItem(name: "rating", value: "g"),
            URLQueryItem(name: "limit", value: "1"),
            URLQueryItem(name: "lang", value: "en")
        ]
        guard let url = components.url else { return .failure(.malformedReply) }
        var request = URLRequest(url: url)
        request.httpMethod = "GET"

        do {
            let (data, response) = try await session.data(for: request)
            guard let http = response as? HTTPURLResponse else {
                return .failure(.transport("No HTTP response"))
            }
            guard (200..<300).contains(http.statusCode) else {
                return .failure(.http(http.statusCode))
            }
            return parse(data: data)
        } catch let error as URLError where error.code == .timedOut {
            return .failure(.timeout)
        } catch {
            return .failure(.transport(error.localizedDescription))
        }
    }

    // MARK: - parsing

    private func parse(data: Data) -> Result<GifResult, Failure> {
        guard let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let array = obj["data"] as? [[String: Any]] else {
            return .failure(.malformedReply)
        }
        guard let first = array.first,
              let images = first["images"] as? [String: Any],
              let animated = images["fixed_height"] as? [String: Any],
              let still = images["fixed_height_still"] as? [String: Any],
              let animatedString = animated["url"] as? String,
              let stillString = still["url"] as? String,
              let animatedURL = URL(string: animatedString),
              let stillURL = URL(string: stillString)
        else {
            return .failure(.noResult)
        }
        let sourceString = (first["url"] as? String) ?? "https://giphy.com"
        let sourceURL = URL(string: sourceString) ?? URL(string: "https://giphy.com")!
        return .success(GifResult(
            animatedURL: animatedURL,
            stillURL: stillURL,
            sourceURL: sourceURL,
            attribution: "Powered by GIPHY"
        ))
    }
}

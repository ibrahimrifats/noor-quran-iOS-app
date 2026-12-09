import NoorCommon

/// Retries failures that may pass (timeout, lost connection, 429, 5xx) after 1 s, 2 s and 4 s,
/// then gives up so the caller can show its cached copy (exponential backoff;
/// the contract allows at most 3 retries so a struggling server isn't hammered).
/// A decorator: it wraps any `HTTPClient` and changes nothing else.
public struct RetryingHTTPClient: HTTPClient {
    private let inner: any HTTPClient
    private let delays: [Duration]

    public init(inner: any HTTPClient, delays: [Duration] = [.seconds(1), .seconds(2), .seconds(4)]) {
        self.inner = inner
        self.delays = delays
    }

    public func get(_ request: HTTPRequest) async -> HTTPResponse {
        var response = await inner.get(request)
        for wait in delays {
            guard response.isRetryable else { return response }
            NoorLog.debug("HTTP", "retry in \(wait)")
            try? await Task.sleep(for: wait)
            if Task.isCancelled { return response }
            response = await inner.get(request)
        }
        return response
    }
}

import Foundation

/// The only way any module talks to the network. Adapters depend on this
/// protocol, so tests use a fake and no test ever opens a socket.
public protocol HTTPClient: Sendable {
    /// Never throws for HTTP or network failures: they come back as `.failed`.
    func get(_ request: HTTPRequest) async -> HTTPResponse
}

public struct HTTPRequest: Hashable, Sendable {
    public let url: String
    /// Sent as If-None-Match, so an unchanged file costs a 304 and no body.
    public let etag: String?

    public init(url: String, etag: String? = nil) {
        self.url = url
        self.etag = etag
    }
}

public enum HTTPResponse: Equatable, Sendable {
    case ok(body: Data, etag: String?)
    case notModified
    /// `status` is nil when no HTTP answer arrived (DNS, timeout, lost connection, TLS).
    case failed(status: Int?, reason: String)
    /// Trying again now would fail the same way: the URL broke the policy, the
    /// answer was not HTTP, or the device has no connection at all. Never retried.
    case refused(reason: String)

    /// Worth another try later: no answer, timeout, rate limit or server error.
    /// `.refused` is not: a retry would only add back-off delay before the same failure.
    public var isRetryable: Bool {
        guard case let .failed(status, _) = self else { return false }
        guard let status else { return true }
        return status == 408 || status == 429 || (500...599).contains(status)
    }
}

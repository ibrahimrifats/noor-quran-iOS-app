import Foundation

/// `HTTPClient` backed by URLSession. Guards every request: HTTPS only (unless
/// the policy allows a debug host), a size cap so a wrong or hostile answer
/// can't fill memory, and no cookies. The User-Agent names the app, never the user.
public struct URLSessionHTTPClient: HTTPClient {
    private let policy: URLPolicy
    private let userAgent: String
    private let maxBodyBytes: Int
    private let session: URLSession

    public init(policy: URLPolicy, appVersion: String, maxBodyBytes: Int = 32 * 1024 * 1024) {
        self.policy = policy
        self.userAgent = "NoorQuran-iOS/\(appVersion)"
        self.maxBodyBytes = maxBodyBytes

        let configuration = URLSessionConfiguration.default
        configuration.timeoutIntervalForRequest = 20
        configuration.timeoutIntervalForResource = 60
        configuration.httpCookieStorage = nil
        configuration.httpShouldSetCookies = false
        configuration.urlCache = nil  // our own FileStore caches, with ETags
        self.session = URLSession(configuration: configuration)
    }

    public func get(_ request: HTTPRequest) async -> HTTPResponse {
        guard policy.isAllowed(request.url), let url = URL(string: request.url) else {
            return .refused(reason: "refused non-HTTPS URL")
        }

        var urlRequest = URLRequest(url: url)
        urlRequest.setValue(userAgent, forHTTPHeaderField: "User-Agent")
        if let etag = request.etag { urlRequest.setValue(etag, forHTTPHeaderField: "If-None-Match") }

        do {
            let (bytes, response) = try await session.bytes(for: urlRequest)
            guard let http = response as? HTTPURLResponse else {
                return .refused(reason: "not an HTTP response")
            }
            // A redirect may have left HTTPS; the final URL must pass the policy too.
            if let finalURL = http.url?.absoluteString, !policy.isAllowed(finalURL) {
                return .refused(reason: "redirected to a non-HTTPS URL")
            }
            if http.statusCode == 304 { return .notModified }
            guard (200...299).contains(http.statusCode) else {
                return .failed(status: http.statusCode, reason: "HTTP \(http.statusCode)")
            }
            if http.expectedContentLength > Int64(maxBodyBytes) {
                return .failed(status: http.statusCode, reason: "body too large")
            }

            var body = Data()
            if http.expectedContentLength > 0 { body.reserveCapacity(Int(http.expectedContentLength)) }
            for try await byte in bytes {
                body.append(byte)
                if body.count > maxBodyBytes { return .failed(status: http.statusCode, reason: "body too large") }
            }
            return .ok(body: body, etag: http.value(forHTTPHeaderField: "ETag"))
        } catch let error as URLError where Self.noRetryCodes.contains(error.code) {
            return .refused(reason: "URLError \(error.code.rawValue)")
        } catch {
            return .failed(status: nil, reason: String(describing: type(of: error)))
        }
    }

    /// No connection at all, or the caller cancelled: retrying within seconds
    /// cannot help, and the caller has a saved copy to show instead.
    /// Timeouts and lost connections stay retryable.
    static let noRetryCodes: Set<URLError.Code> = [
        .notConnectedToInternet, .dataNotAllowed, .internationalRoamingOff, .cancelled,
    ]
}

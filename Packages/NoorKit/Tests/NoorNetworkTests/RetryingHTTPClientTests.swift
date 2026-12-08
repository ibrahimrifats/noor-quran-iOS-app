import Foundation
import Testing
@testable import NoorNetwork

/// Answers from a script, in order, and counts calls.
actor ScriptedClient: HTTPClient {
    private var answers: [HTTPResponse]
    private(set) var calls = 0

    init(_ answers: [HTTPResponse]) {
        self.answers = answers
    }

    func get(_ request: HTTPRequest) async -> HTTPResponse {
        calls += 1
        return answers.removeFirst()
    }
}

struct RetryingHTTPClientTests {
    let request = HTTPRequest(url: "https://x.org/a.json")
    let noWait: [Duration] = [.zero, .zero, .zero]

    @Test func retriesServerErrorsThenSucceeds() async {
        let inner = ScriptedClient([.failed(status: 503, reason: ""), .failed(status: nil, reason: ""), .ok(body: Data([1]), etag: nil)])
        let response = await RetryingHTTPClient(inner: inner, delays: noWait).get(request)
        #expect(response == .ok(body: Data([1]), etag: nil))
        #expect(await inner.calls == 3)
    }

    @Test func neverRetriesNotFound() async {
        let inner = ScriptedClient([.failed(status: 404, reason: "")])
        _ = await RetryingHTTPClient(inner: inner, delays: noWait).get(request)
        #expect(await inner.calls == 1)
    }

    @Test func givesUpAfterThreeRetries() async {
        let inner = ScriptedClient(Array(repeating: .failed(status: 500, reason: ""), count: 4))
        let response = await RetryingHTTPClient(inner: inner, delays: noWait).get(request)
        #expect(response.isRetryable)
        #expect(await inner.calls == 4)
    }
}

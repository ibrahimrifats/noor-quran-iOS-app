import Testing
import Foundation
import NoorModel
import NoorNetwork
@testable import NoorData

func testConfig(_ dataBaseURLs: String...) -> AppConfig {
    AppConfig(
        contractVersion: 1,
        dataBaseURLs: dataBaseURLs,
        apiBaseURL: "https://site.test",
        audio: AudioConfig(reciter: "alafasy-128kbps", sources: ["https://audio.test"], startTimeoutMs: 8_000),
        minAppVersion: "1.0.0",
        features: [:]
    )
}

struct FixedConfig: AppConfigSource {
    let config: AppConfig
    func current() async -> AppConfig { config }
    func refresh() async -> AppConfig { config }
}

/// Answers by URL; records every request.
actor FakeHTTPClient: HTTPClient {
    private let answers: [String: HTTPResponse]
    private(set) var requested: [HTTPRequest] = []

    init(_ answers: [String: HTTPResponse] = [:]) {
        self.answers = answers
    }

    func get(_ request: HTTPRequest) async -> HTTPResponse {
        requested.append(request)
        return answers[request.url] ?? .failed(status: nil, reason: "offline")
    }
}

enum Fixture {
    /// Real files from learn-quran-with-ai/data/contract/fixtures (copied by `make contract`).
    static func data(_ path: String) throws -> Data {
        let root = try #require(Bundle.module.resourceURL)
        return try Data(contentsOf: root.appendingPathComponent("Fixtures/\(path)"))
    }

    static func decode<T: Decodable>(_ type: T.Type, _ path: String) throws -> T {
        try JSONDecoder().decode(type, from: data(path))
    }
}

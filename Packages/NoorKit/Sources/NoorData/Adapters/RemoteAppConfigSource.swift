import Foundation
import NoorCommon
import NoorModel
import NoorNetwork
import NoorStorage

/// app-config.json: the last good download, else the copy bundled in the app
/// (Sources/NoorData/Resources/app-config.json). A broken or unexpected file
/// is logged and ignored, so the server can never stop the app from reading.
public actor RemoteAppConfigSource: AppConfigSource {
    private static let supportedContract = 1
    private static let cachePath = "app-config.json"

    private let url: String
    private let supabaseURL: String
    private let http: any HTTPClient
    private let cache: any FileStore
    private let bundledJSON: Data
    private var loaded: AppConfig?

    public init(url: String, supabaseURL: String, http: any HTTPClient, cache: any FileStore) {
        self.init(url: url, supabaseURL: supabaseURL, http: http, cache: cache, bundledJSON: BundledResource.data(named: "app-config"))
    }

    init(url: String, supabaseURL: String, http: any HTTPClient, cache: any FileStore, bundledJSON: Data) {
        self.url = url
        self.supabaseURL = supabaseURL
        self.http = http
        self.cache = cache
        self.bundledJSON = bundledJSON
    }

    public func current() async -> AppConfig {
        if let loaded { return loaded }
        let cached = (try? await cache.read(Self.cachePath)).flatMap { parse($0.data) }
        guard let config = cached ?? parse(bundledJSON) else {
            preconditionFailure("The bundled app-config.json is invalid")
        }
        loaded = config
        return config
    }

    @discardableResult
    public func refresh() async -> AppConfig {
        let cached = try? await cache.read(Self.cachePath)
        if case let .ok(body, etag) = await http.get(HTTPRequest(url: url, etag: cached?.etag)), let fresh = parse(body) {
            try? await cache.write(Self.cachePath, data: body, etag: etag)
            loaded = fresh
            return fresh
        }
        return await current()
    }

    private func parse(_ data: Data) -> AppConfig? {
        do {
            let dto = try JSONDecoder().decode(AppConfigDTO.self, from: data)
            guard dto.contractVersion == Self.supportedContract else {
                NoorLog.warning("Config", "Ignoring app-config: contract v\(dto.contractVersion)")
                return nil
            }
            let config = dto.toModel(supabaseURL: supabaseURL)
            guard !config.dataBaseURLs.isEmpty, !config.audio.sources.isEmpty else { return nil }
            return config
        } catch {
            NoorLog.warning("Config", "Ignoring app-config: \(error)")
            return nil
        }
    }
}

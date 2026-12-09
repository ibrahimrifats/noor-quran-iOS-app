import Foundation
import NoorCommon
import NoorNetwork
import NoorStorage

/// Static files, offline first (docs/architecture.md "Data and offline"):
///
/// 1. a reader's download, if they kept this file
/// 2. the cache, if it is younger than `maxAge` (Quran files rarely change)
/// 3. each data host from app-config, in order (ETag, so unchanged = 304)
/// 4. a stale cached copy, so reading works offline however old it is
///
/// Only then does it fail. Each step is logged with the path, never user data.
public struct CachedQuranDataFiles: QuranDataFiles {
    private let config: any AppConfigSource
    private let http: any HTTPClient
    private let cache: any FileStore
    private let downloads: any FileStore
    private let bundled: (@Sendable (String) -> Data?)?
    private let maxAge: TimeInterval
    private let now: @Sendable () -> Date

    public init(
        config: any AppConfigSource, http: any HTTPClient, cache: any FileStore, downloads: any FileStore,
        bundled: (@Sendable (String) -> Data?)? = nil,
        maxAge: TimeInterval = 24 * 60 * 60, now: @escaping @Sendable () -> Date = { Date() }
    ) {
        self.config = config
        self.http = http
        self.cache = cache
        self.downloads = downloads
        self.bundled = bundled
        self.maxAge = maxAge
        self.now = now
    }

    public func get(_ path: String) async throws -> Data {
        if let kept = try await downloads.read(path) { return kept.data }

        let cached = try await cache.read(path)
        if let cached, now().timeIntervalSince(cached.savedAt) < maxAge { return cached.data }

        if BundledQuranFiles.isImmutableBundled(path), let bundledData = bundled?(path) {
            return bundledData
        }

        for base in await config.current().dataBaseURLs {
            switch await http.get(HTTPRequest(url: "\(base)/\(path)", etag: cached?.etag)) {
            case let .ok(body, etag):
                try await cache.write(path, data: body, etag: etag)
                return body
            case .notModified:
                if let cached {
                    try await cache.write(path, data: cached.data, etag: cached.etag)
                    return cached.data
                }
            case let .failed(status, reason):
                NoorLog.debug("Data", "\(path) from \(base) failed (\(status.map(String.init) ?? reason))")
            }
        }

        if let cached {
            NoorLog.info("Data", "\(path): offline, using the saved copy")
            return cached.data
        }
        if let bundledData = bundled?(path) {
            NoorLog.info("Data", "\(path): offline, using the bundled copy")
            return bundledData
        }
        throw DataUnavailable(path: path)
    }
}

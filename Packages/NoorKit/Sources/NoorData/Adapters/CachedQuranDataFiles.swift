import Foundation
import NoorCommon
import NoorNetwork
import NoorStorage

/// Static files, offline first (docs/architecture.md "Data and offline").
/// The reading path never waits on the network when the device has any copy:
///
/// 1. a reader's download, if they kept this file
/// 2. the cache, however old; older than `maxAge` also starts a background
///    refresh (ETag, so unchanged = 304), which the next read sees
/// 3. the bundled copy; a mutable bundled file (a manifest) also starts a
///    background refresh
/// 4. only with no copy at all: each data host from app-config, in order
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
    private let refreshes = BackgroundRefreshes()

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

        if let cached = try await cache.read(path) {
            if now().timeIntervalSince(cached.savedAt) >= maxAge {
                await refreshes.start(path) { [self] in _ = await fetch(path, etag: cached.etag) }
            }
            return cached.data
        }

        if let bundledData = bundled?(path) {
            if !BundledQuranFiles.isImmutableBundled(path) {
                await refreshes.start(path) { [self] in _ = await fetch(path, etag: nil) }
            }
            return bundledData
        }

        if let body = await fetch(path, etag: nil) { return body }
        throw DataUnavailable(path: path)
    }

    /// Asks each data host in order. Stores and returns a new body; nil when
    /// no host sent one (all failed, or a 304 confirmed the cached copy).
    private func fetch(_ path: String, etag: String?) async -> Data? {
        for base in await config.current().dataBaseURLs {
            switch await http.get(HTTPRequest(url: "\(base)/\(path)", etag: etag)) {
            case let .ok(body, newEtag):
                try? await cache.write(path, data: body, etag: newEtag)
                return body
            case .notModified:
                try? await cache.markFresh(path)
                return nil
            case let .failed(status, reason):
                NoorLog.debug("Data", "\(path) from \(base) failed (\(status.map(String.init) ?? reason))")
            case let .refused(reason):
                NoorLog.debug("Data", "\(path) from \(base) refused (\(reason))")
            }
        }
        return nil
    }

    /// For tests: waits for every background refresh started so far.
    func settleRefreshes() async {
        await refreshes.settle()
    }
}

/// At most one background refresh per path: a reader paging through surahs
/// may read the same stale manifest many times before the first refresh ends.
actor BackgroundRefreshes {
    private var running: [String: Task<Void, Never>] = [:]

    func start(_ path: String, _ work: @escaping @Sendable () async -> Void) {
        guard running[path] == nil else { return }
        running[path] = Task(priority: .utility) {
            await work()
            self.finish(path)
        }
    }

    func settle() async {
        while let task = running.values.first {
            await task.value
        }
    }

    private func finish(_ path: String) {
        running[path] = nil
    }
}

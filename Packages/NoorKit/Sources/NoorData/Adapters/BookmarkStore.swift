import Foundation
import NoorModel

/// On-device saved ayat store (Task 013). Up to 500 bookmarks, never uploaded.
public protocol BookmarkStore: Sendable {
    func all() -> AsyncStream<[Bookmark]>
    func toggle(_ ayah: AyahRef) async throws
    func update(_ bookmark: Bookmark) async throws
}

/// On-device liked ayat store for Verse Flow (never uploaded).
public protocol LikeStore: Sendable {
    func all() async -> Set<AyahRef>
    @discardableResult
    func toggle(_ ayah: AyahRef) async -> Bool
}

public actor UserDefaultsBookmarkStore: BookmarkStore {
    private let defaults: UserDefaults
    private let key: String
    private var items: [Bookmark]
    private var continuations: [UUID: AsyncStream<[Bookmark]>.Continuation] = [:]

    public init(suiteName: String? = nil, key: String = "noor.bookmarks.v1") {
        let resolved = suiteName.flatMap(UserDefaults.init(suiteName:)) ?? .standard
        self.defaults = resolved
        self.key = key
        if let data = resolved.data(forKey: key),
           let decoded = try? JSONDecoder().decode([Bookmark].self, from: data) {
            self.items = decoded.sorted { $0.createdAt > $1.createdAt }
        } else {
            self.items = []
        }
    }

    public nonisolated func all() -> AsyncStream<[Bookmark]> {
        let id = UUID()
        return AsyncStream { continuation in
            Task { await self.register(id: id, continuation: continuation) }
            continuation.onTermination = { @Sendable _ in
                Task { await self.unregister(id: id) }
            }
        }
    }

    public func toggle(_ ayah: AyahRef) async throws {
        if let idx = items.firstIndex(where: { $0.ayah == ayah }) {
            items.remove(at: idx)
        } else {
            guard items.count < Bookmark.maxCount else { throw BookmarkError.limitReached }
            items.insert(Bookmark(ayah: ayah), at: 0)
        }
        persistAndBroadcast()
    }

    public func update(_ bookmark: Bookmark) async throws {
        if let idx = items.firstIndex(where: { $0.ayah == bookmark.ayah }) {
            items[idx] = bookmark
        } else {
            guard items.count < Bookmark.maxCount else { throw BookmarkError.limitReached }
            items.insert(bookmark, at: 0)
        }
        persistAndBroadcast()
    }

    private func register(id: UUID, continuation: AsyncStream<[Bookmark]>.Continuation) {
        continuations[id] = continuation
        continuation.yield(items)
    }

    private func unregister(id: UUID) {
        continuations.removeValue(forKey: id)
    }

    private func persistAndBroadcast() {
        if let data = try? JSONEncoder().encode(items) {
            defaults.set(data, forKey: key)
        }
        for continuation in continuations.values {
            continuation.yield(items)
        }
    }
}

public actor InMemoryBookmarkStore: BookmarkStore {
    private var items: [Bookmark]
    private var continuations: [UUID: AsyncStream<[Bookmark]>.Continuation] = [:]

    public init(initial: [Bookmark] = []) {
        self.items = initial
    }

    public nonisolated func all() -> AsyncStream<[Bookmark]> {
        let id = UUID()
        return AsyncStream { continuation in
            Task { await self.register(id: id, continuation: continuation) }
            continuation.onTermination = { @Sendable _ in
                Task { await self.unregister(id: id) }
            }
        }
    }

    public func toggle(_ ayah: AyahRef) async throws {
        if let idx = items.firstIndex(where: { $0.ayah == ayah }) {
            items.remove(at: idx)
        } else {
            guard items.count < Bookmark.maxCount else { throw BookmarkError.limitReached }
            items.insert(Bookmark(ayah: ayah), at: 0)
        }
        for continuation in continuations.values {
            continuation.yield(items)
        }
    }

    public func update(_ bookmark: Bookmark) async throws {
        if let idx = items.firstIndex(where: { $0.ayah == bookmark.ayah }) {
            items[idx] = bookmark
        } else {
            guard items.count < Bookmark.maxCount else { throw BookmarkError.limitReached }
            items.insert(bookmark, at: 0)
        }
        for continuation in continuations.values {
            continuation.yield(items)
        }
    }

    private func register(id: UUID, continuation: AsyncStream<[Bookmark]>.Continuation) {
        continuations[id] = continuation
        continuation.yield(items)
    }

    private func unregister(id: UUID) {
        continuations.removeValue(forKey: id)
    }
}

public actor UserDefaultsLikeStore: LikeStore {
    private let defaults: UserDefaults
    private let key: String
    private var likes: Set<AyahRef>

    public init(suiteName: String? = nil, key: String = "noor.likes.v1") {
        let resolved = suiteName.flatMap(UserDefaults.init(suiteName:)) ?? .standard
        self.defaults = resolved
        self.key = key
        if let data = resolved.data(forKey: key),
           let decoded = try? JSONDecoder().decode([AyahRef].self, from: data) {
            self.likes = Set(decoded)
        } else {
            self.likes = []
        }
    }

    public func all() async -> Set<AyahRef> { likes }

    @discardableResult
    public func toggle(_ ayah: AyahRef) async -> Bool {
        let nowLiked: Bool
        if likes.contains(ayah) {
            likes.remove(ayah)
            nowLiked = false
        } else {
            likes.insert(ayah)
            nowLiked = true
        }
        if let data = try? JSONEncoder().encode(Array(likes)) {
            defaults.set(data, forKey: key)
        }
        return nowLiked
    }
}

public actor InMemoryLikeStore: LikeStore {
    private var likes: Set<AyahRef>

    public init(initial: Set<AyahRef> = []) {
        self.likes = initial
    }

    public func all() async -> Set<AyahRef> { likes }

    @discardableResult
    public func toggle(_ ayah: AyahRef) async -> Bool {
        if likes.contains(ayah) {
            likes.remove(ayah)
            return false
        } else {
            likes.insert(ayah)
            return true
        }
    }
}

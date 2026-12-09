import Foundation

/// A saved/bookmarked ayah on the device (Task 013). Never uploaded.
public struct Bookmark: Hashable, Sendable, Codable, Identifiable {
    public static let maxCount = 500

    public let ayah: AyahRef
    public var note: String
    public var tags: [String]
    public let createdAt: Date

    public var id: AyahRef { ayah }

    public init(ayah: AyahRef, note: String = "", tags: [String] = [], createdAt: Date = Date()) {
        self.ayah = ayah
        self.note = note
        self.tags = tags
        self.createdAt = createdAt
    }
}

public enum BookmarkError: Error, Equatable, Sendable {
    case limitReached
}

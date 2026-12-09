import Foundation

public enum FeedbackType: String, CaseIterable, Hashable, Sendable, Codable {
    case bug
    case idea
    case content
    case praise
}

public enum FeedbackArea: String, CaseIterable, Hashable, Sendable, Codable {
    case reader
    case audio
    case aiPractice = "ai_practice"
    case ramadan
    case other
}

public struct FeedbackInput: Hashable, Sendable, Codable {
    public static let maxMessageLength = 1000

    public let rating: Int
    public let type: FeedbackType
    public let area: FeedbackArea
    public let message: String
    public let includeDeviceInfo: Bool
    public let pagePath: String

    public init(
        rating: Int,
        type: FeedbackType,
        area: FeedbackArea,
        message: String,
        includeDeviceInfo: Bool = true,
        pagePath: String
    ) {
        self.rating = min(max(rating, 1), 5)
        self.type = type
        self.area = area
        self.message = message.trimmingCharacters(in: .whitespacesAndNewlines)
        self.includeDeviceInfo = includeDeviceInfo
        self.pagePath = pagePath
    }

    public var isValid: Bool {
        (1...5).contains(rating)
            && !message.isEmpty
            && message.count <= Self.maxMessageLength
    }
}

public enum FeedbackError: Error, Equatable, Sendable {
    case invalidMessage
    case rateLimited
    case notConfigured
    case sendFailed
}

/// A signed-in Noor user (optional — reading never requires an account).
public struct AppUser: Hashable, Sendable, Codable, Identifiable {
    public let id: String
    public let email: String?
    public let displayName: String?
    public let avatarURL: String?

    public init(id: String, email: String? = nil, displayName: String? = nil, avatarURL: String? = nil) {
        self.id = id
        self.email = email
        self.displayName = displayName
        self.avatarURL = avatarURL
    }
}

import NoorModel

/// Optional Google sign-in through Supabase Auth (PKCE). Reading never requires sign-in.
public protocol AuthSession: Sendable {
    var user: AppUser? { get async }
    func signInWithGoogle() async throws
    func signOut() async throws
}

public enum AuthError: Error, Equatable, Sendable {
    case notConfigured
    case invalidCallbackURL
    case tokenExchangeFailed(Int?)
    case presentationUnavailable
}

/// Local fake for previews and tests.
public actor MockAuthSession: AuthSession {
    private var currentUser: AppUser?

    public init(user: AppUser? = nil) {
        self.currentUser = user
    }

    public var user: AppUser? { currentUser }

    public func signInWithGoogle() async throws {
        currentUser = AppUser(id: "preview-user", email: "reader@example.com", displayName: "Noor Reader")
    }

    public func signOut() async throws {
        currentUser = nil
    }
}

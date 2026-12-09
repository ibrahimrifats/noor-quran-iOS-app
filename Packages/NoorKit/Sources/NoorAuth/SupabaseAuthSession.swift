import AuthenticationServices
import Foundation
import NoorCommon
import NoorModel
#if canImport(UIKit)
import UIKit
#endif

/// Stored OAuth session persisted in `SecureStore` (never logged, never backed up).
public struct StoredAuthSession: Codable, Sendable, Equatable {
    public let accessToken: String
    public let refreshToken: String?
    public let user: AppUser

    public init(accessToken: String, refreshToken: String?, user: AppUser) {
        self.accessToken = accessToken
        self.refreshToken = refreshToken
        self.user = user
    }
}

/// Google sign-in via Supabase Auth using `ASWebAuthenticationSession` + PKCE,
/// and Sign in with Apple via the native sheet + Supabase's id_token grant.
/// Uses the publishable key only; tokens are stored in Keychain (`ThisDeviceOnly`).
public actor SupabaseAuthSession: AuthSession {
    private static let sessionAccount = "supabase.session.v1"

    private let supabaseURL: String
    private let publishableKey: String
    private let store: any SecureStore
    private let urlSession: URLSession
    private var cachedSession: StoredAuthSession?
    private var hasLoaded = false

    public init(
        supabaseURL: String,
        publishableKey: String,
        store: any SecureStore = KeychainSecureStore(),
        urlSession: URLSession = .shared
    ) {
        self.supabaseURL = supabaseURL.hasSuffix("/") ? String(supabaseURL.dropLast()) : supabaseURL
        self.publishableKey = publishableKey
        self.store = store
        self.urlSession = urlSession
    }

    public var isConfigured: Bool {
        !supabaseURL.isEmpty
            && !supabaseURL.contains("YOUR-PROJECT")
            && supabaseURL.hasPrefix("https://")
            && !publishableKey.isEmpty
    }

    public var user: AppUser? {
        get async {
            await loadIfNeeded()
            return cachedSession?.user
        }
    }

    public func accessToken() async -> String? {
        await loadIfNeeded()
        return cachedSession?.accessToken
    }

    public func signInWithGoogle() async throws {
        guard isConfigured else { throw AuthError.notConfigured }

        let pkce = PKCE.generate()
        var components = URLComponents(string: "\(supabaseURL)/auth/v1/authorize")
        components?.queryItems = [
            URLQueryItem(name: "provider", value: "google"),
            URLQueryItem(name: "redirect_to", value: PKCE.redirectURI),
            URLQueryItem(name: "code_challenge", value: pkce.challenge),
            URLQueryItem(name: "code_challenge_method", value: "S256"),
        ]
        guard let authURL = components?.url else { throw AuthError.notConfigured }

        guard let callbackURL = try await authenticateInSystemBrowser(url: authURL) else {
            // Cancelled by user: return quietly (Task 019 acceptance criterion).
            return
        }

        guard let code = PKCE.extractAuthorizationCode(from: callbackURL) else {
            throw AuthError.invalidCallbackURL
        }

        let session = try await exchangeCode(code, verifier: pkce.verifier)
        try await persist(session)
    }

    /// Native Sign in with Apple, then Supabase's id_token grant. The nonce is
    /// fresh per attempt: Apple signs its hash, Supabase verifies the raw value.
    public func signInWithApple() async throws {
        guard isConfigured else { throw AuthError.notConfigured }
        let nonce = AppleNonce.generate()
        let coordinator = await AppleSignInCoordinator()
        guard let credential = try await coordinator.signIn(hashedNonce: nonce.hashed) else {
            return // Cancelled by the reader: return quietly, like Google.
        }
        let session = try await postToken(
            grant: "id_token",
            body: ["provider": "apple", "id_token": credential.identityToken, "nonce": nonce.raw],
            fallbackName: credential.fullName
        )
        try await persist(session)
    }

    public func signOut() async throws {
        await loadIfNeeded()
        let token = cachedSession?.accessToken
        cachedSession = nil
        try await store.delete(account: Self.sessionAccount)

        if let token, isConfigured, let url = URL(string: "\(supabaseURL)/auth/v1/logout") {
            var request = URLRequest(url: url)
            request.httpMethod = "POST"
            request.setValue(publishableKey, forHTTPHeaderField: "apikey")
            request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
            _ = try? await urlSession.data(for: request)
        }
    }

    /// Exposed for unit testing session persistence round-trips.
    public func persist(_ session: StoredAuthSession) async throws {
        let data = try JSONEncoder().encode(session)
        try await store.write(account: Self.sessionAccount, data: data)
        cachedSession = session
        hasLoaded = true
    }

    private func loadIfNeeded() async {
        guard !hasLoaded else { return }
        hasLoaded = true
        guard let data = try? await store.read(account: Self.sessionAccount),
              let session = try? JSONDecoder().decode(StoredAuthSession.self, from: data) else {
            cachedSession = nil
            return
        }
        cachedSession = session
    }

    private func exchangeCode(_ code: String, verifier: String) async throws -> StoredAuthSession {
        try await postToken(grant: "pkce", body: [
            "auth_code": code,
            "code_verifier": verifier,
        ])
    }

    /// One token endpoint for both providers. Logs only the status, never the body.
    private func postToken(
        grant: String,
        body: [String: String],
        fallbackName: String? = nil
    ) async throws -> StoredAuthSession {
        guard let url = URL(string: "\(supabaseURL)/auth/v1/token?grant_type=\(grant)") else {
            throw AuthError.notConfigured
        }
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue(publishableKey, forHTTPHeaderField: "apikey")
        request.httpBody = try JSONEncoder().encode(body)

        let (data, response) = try await urlSession.data(for: request)
        let status = (response as? HTTPURLResponse)?.statusCode
        guard let status, (200...299).contains(status) else {
            NoorLog.debug("Auth", "\(grant) token exchange failed with status \(status.map(String.init) ?? "unknown")")
            throw AuthError.tokenExchangeFailed(status)
        }

        let dto = try JSONDecoder().decode(TokenResponseDTO.self, from: data)
        let user = AppUser(
            id: dto.user.id,
            email: dto.user.email,
            displayName: dto.user.userMetadata?.fullName ?? dto.user.userMetadata?.name ?? fallbackName,
            avatarURL: dto.user.userMetadata?.avatarURL
        )
        return StoredAuthSession(
            accessToken: dto.accessToken,
            refreshToken: dto.refreshToken,
            user: user
        )
    }

    @MainActor
    private func authenticateInSystemBrowser(url: URL) async throws -> URL? {
        try await withCheckedThrowingContinuation { continuation in
            let anchor = PresentationAnchorProvider()
            let session = ASWebAuthenticationSession(
                url: url,
                callbackURLScheme: PKCE.callbackScheme
            ) { callbackURL, error in
                _ = anchor
                if let error = error as? ASWebAuthenticationSessionError, error.code == .canceledLogin {
                    continuation.resume(returning: nil)
                } else if let error {
                    continuation.resume(throwing: error)
                } else {
                    continuation.resume(returning: callbackURL)
                }
            }
            session.presentationContextProvider = anchor
            session.prefersEphemeralWebBrowserSession = false
            if !session.start() {
                continuation.resume(throwing: AuthError.presentationUnavailable)
            }
        }
    }
}

private struct TokenResponseDTO: Decodable {
    struct UserMetadata: Decodable {
        let fullName: String?
        let name: String?
        let avatarURL: String?

        enum CodingKeys: String, CodingKey {
            case fullName = "full_name"
            case name
            case avatarURL = "avatar_url"
        }
    }

    struct UserDTO: Decodable {
        let id: String
        let email: String?
        let userMetadata: UserMetadata?

        enum CodingKeys: String, CodingKey {
            case id, email
            case userMetadata = "user_metadata"
        }
    }

    let accessToken: String
    let refreshToken: String?
    let user: UserDTO

    enum CodingKeys: String, CodingKey {
        case accessToken = "access_token"
        case refreshToken = "refresh_token"
        case user
    }
}

@MainActor
private final class PresentationAnchorProvider: NSObject, ASWebAuthenticationPresentationContextProviding {
    func presentationAnchor(for session: ASWebAuthenticationSession) -> ASPresentationAnchor {
        #if canImport(UIKit)
        let scene = UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .first { $0.activationState == .foregroundActive }
            ?? UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first
        if let window = scene?.windows.first(where: \.isKeyWindow) ?? scene?.windows.first {
            return window
        }
        return ASPresentationAnchor()
        #else
        return ASPresentationAnchor()
        #endif
    }
}

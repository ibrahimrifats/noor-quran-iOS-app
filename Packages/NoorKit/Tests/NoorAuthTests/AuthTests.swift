import Foundation
import NoorAuth
import NoorModel
import Testing

struct AuthTests {
    @Test func pkceGeneratesNonEmptyVerifierAndChallenge() {
        let pair = PKCE.generate()
        #expect(!pair.verifier.isEmpty)
        #expect(!pair.challenge.isEmpty)
        #expect(pair.verifier != pair.challenge)
        #expect(!pair.verifier.contains("="))
        #expect(!pair.challenge.contains("="))
    }

    @Test func callbackURLValidationAcceptsOnlyExactSchemeAndHost() {
        let valid = URL(string: "com.noor.quran://auth-callback?code=abc123")!
        #expect(PKCE.extractAuthorizationCode(from: valid) == "abc123")

        let wrongScheme = URL(string: "https://auth-callback?code=abc123")!
        #expect(PKCE.extractAuthorizationCode(from: wrongScheme) == nil)

        let wrongHost = URL(string: "com.noor.quran://other-host?code=abc123")!
        #expect(PKCE.extractAuthorizationCode(from: wrongHost) == nil)

        let missingCode = URL(string: "com.noor.quran://auth-callback")!
        #expect(PKCE.extractAuthorizationCode(from: missingCode) == nil)
    }

    @Test func sessionStoreRoundTripAndSignOut() async throws {
        let store = InMemorySecureStore()
        let session = SupabaseAuthSession(
            supabaseURL: "https://example.supabase.co",
            publishableKey: "sb_publishable_test",
            store: store
        )

        #expect(await session.user == nil)

        let stored = StoredAuthSession(
            accessToken: "access-token",
            refreshToken: "refresh-token",
            user: AppUser(id: "u1", email: "user@example.com", displayName: "Reader")
        )
        try await session.persist(stored)

        // New instance backed by the same secure store simulates an app restart.
        let restarted = SupabaseAuthSession(
            supabaseURL: "https://example.supabase.co",
            publishableKey: "sb_publishable_test",
            store: store
        )
        #expect(await restarted.user == stored.user)

        try await restarted.signOut()
        #expect(await restarted.user == nil)
    }
}

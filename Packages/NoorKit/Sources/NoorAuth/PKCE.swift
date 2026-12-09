import CryptoKit
import Foundation
import Security

/// OAuth 2.0 PKCE helpers and strict callback URL validation for `com.noor.quran://auth-callback`.
public enum PKCE {
    public static let callbackScheme = "com.noor.quran"
    public static let callbackHost = "auth-callback"
    public static let redirectURI = "\(callbackScheme)://\(callbackHost)"

    public struct Pair: Sendable, Equatable {
        public let verifier: String
        public let challenge: String
    }

    public static func generate() -> Pair {
        let verifier = base64URL(Data(secureRandomBytes(32)))
        let hash = SHA256.hash(data: Data(verifier.utf8))
        let challenge = base64URL(Data(hash))
        return Pair(verifier: verifier, challenge: challenge)
    }

    /// Validates that the callback URL matches our exact scheme & host and extracts `code`.
    public static func extractAuthorizationCode(from url: URL) -> String? {
        guard let components = URLComponents(url: url, resolvingAgainstBaseURL: false),
              components.scheme?.lowercased() == callbackScheme,
              components.host?.lowercased() == callbackHost,
              let code = components.queryItems?.first(where: { $0.name == "code" })?.value,
              !code.isEmpty else {
            return nil
        }
        return code
    }

    /// Cryptographically secure bytes. `SystemRandomNumberGenerator` is backed by
    /// the kernel CSPRNG on Apple platforms and cannot fail, unlike
    /// `SecRandomCopyBytes`, whose error status was easy to ignore.
    static func secureRandomBytes(_ count: Int) -> [UInt8] {
        var generator = SystemRandomNumberGenerator()
        return (0..<count).map { _ in UInt8.random(in: .min ... .max, using: &generator) }
    }

    public static func base64URL(_ data: Data) -> String {
        data.base64EncodedString()
            .replacingOccurrences(of: "+", with: "-")
            .replacingOccurrences(of: "/", with: "_")
            .replacingOccurrences(of: "=", with: "")
    }
}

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
        var bytes = [UInt8](repeating: 0, count: 32)
        _ = SecRandomCopyBytes(kSecRandomDefault, bytes.count, &bytes)
        let verifier = base64URL(Data(bytes))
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

    public static func base64URL(_ data: Data) -> String {
        data.base64EncodedString()
            .replacingOccurrences(of: "+", with: "-")
            .replacingOccurrences(of: "/", with: "_")
            .replacingOccurrences(of: "=", with: "")
    }
}

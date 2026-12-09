import AuthenticationServices
import CryptoKit
import Foundation
#if canImport(UIKit)
import UIKit
#endif

/// The one-time value that binds Apple's identity token to this sign-in.
/// Apple gets the SHA-256 hash; Supabase gets the raw value and checks that
/// it hashes to the `nonce` claim inside the token (replay protection).
struct AppleNonce: Sendable, Equatable {
    let raw: String
    var hashed: String { Self.sha256Hex(raw) }

    static func generate() -> AppleNonce {
        AppleNonce(raw: PKCE.base64URL(Data(PKCE.secureRandomBytes(32))))
    }

    static func sha256Hex(_ value: String) -> String {
        SHA256.hash(data: Data(value.utf8)).map { String(format: "%02x", $0) }.joined()
    }
}

/// What Apple returns. `fullName` is sent only on the very first sign-in.
struct AppleCredential: Sendable {
    let identityToken: String
    let fullName: String?
}

/// Runs the system "Sign in with Apple" sheet. Returns nil when the reader cancels.
@MainActor
final class AppleSignInCoordinator: NSObject {
    private var continuation: CheckedContinuation<AppleCredential?, any Error>?
    // Held so the controller lives until its delegate is called.
    private var controller: ASAuthorizationController?

    func signIn(hashedNonce: String) async throws -> AppleCredential? {
        try await withCheckedThrowingContinuation { continuation in
            self.continuation = continuation
            let request = ASAuthorizationAppleIDProvider().createRequest()
            request.requestedScopes = [.fullName, .email]
            request.nonce = hashedNonce
            let controller = ASAuthorizationController(authorizationRequests: [request])
            controller.delegate = self
            controller.presentationContextProvider = self
            self.controller = controller
            controller.performRequests()
        }
    }

    private func finish(_ result: Result<AppleCredential?, any Error>) {
        continuation?.resume(with: result)
        continuation = nil
        controller = nil
    }

    static func displayName(_ components: PersonNameComponents?) -> String? {
        guard let components else { return nil }
        let name = PersonNameComponentsFormatter.localizedString(from: components, style: .default)
        return name.isEmpty ? nil : name
    }
}

extension AppleSignInCoordinator: @preconcurrency ASAuthorizationControllerDelegate {
    func authorizationController(
        controller: ASAuthorizationController,
        didCompleteWithAuthorization authorization: ASAuthorization
    ) {
        guard let credential = authorization.credential as? ASAuthorizationAppleIDCredential,
              let tokenData = credential.identityToken,
              let token = String(data: tokenData, encoding: .utf8) else {
            finish(.failure(AuthError.tokenExchangeFailed(nil)))
            return
        }
        finish(.success(AppleCredential(identityToken: token, fullName: Self.displayName(credential.fullName))))
    }

    func authorizationController(controller: ASAuthorizationController, didCompleteWithError error: any Error) {
        if let error = error as? ASAuthorizationError, error.code == .canceled {
            finish(.success(nil))
        } else {
            finish(.failure(error))
        }
    }
}

extension AppleSignInCoordinator: @preconcurrency ASAuthorizationControllerPresentationContextProviding {
    func presentationAnchor(for controller: ASAuthorizationController) -> ASPresentationAnchor {
        #if canImport(UIKit)
        let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
        let scene = scenes.first { $0.activationState == .foregroundActive } ?? scenes.first
        if let window = scene?.windows.first(where: \.isKeyWindow) ?? scene?.windows.first {
            return window
        }
        #endif
        return ASPresentationAnchor()
    }
}

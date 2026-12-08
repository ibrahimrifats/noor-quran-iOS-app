import Foundation

/// HTTPS only (docs/api/mobile-contract.md rule 4). The one exception is the
/// hosts a debug build lists, to reach the local web app (make dev in the web repo).
public struct URLPolicy: Sendable {
    private let cleartextHosts: Set<String>

    public init(cleartextHosts: Set<String> = []) {
        self.cleartextHosts = cleartextHosts
    }

    public func isAllowed(_ url: String) -> Bool {
        guard let components = URLComponents(string: url), let host = components.host, !host.isEmpty else {
            return false
        }
        switch components.scheme?.lowercased() {
        case "https": return true
        case "http": return cleartextHosts.contains(host)
        default: return false
        }
    }
}

import Foundation

public struct CalibrationStatus: Sendable {
    public enum Error: Swift.Error, Sendable {
        case invalidJSON
    }

    private let statuses: [String: String]
    public let tokensSHA256: String?

    public init(calibrationJSON: Data, context: String) throws {
        guard let root = try JSONSerialization.jsonObject(with: calibrationJSON) as? [String: Any] else {
            throw Error.invalidJSON
        }
        self.tokensSHA256 = root["tokens_sha256"] as? String

        var map: [String: String] = [:]
        if let contexts = root["contexts"] as? [String: Any],
           let ctx = contexts[context] as? [String: Any] {
            if let sites = ctx["sites"] as? [String: Any] {
                for (cls, rawSite) in sites {
                    if let siteObj = rawSite as? [String: Any],
                       let status = siteObj["status"] as? String {
                        map[cls] = status
                    }
                }
            }
            if let madd = ctx["madd"] as? [String: Any] {
                if let status = madd["status"] as? String {
                    map["madd"] = status
                }
                if let cuts = madd["cuts"] as? [String: Any],
                   let lazim = cuts["lazim"] as? [String: Any],
                   let lazimStatus = lazim["status"] as? String {
                    map["lazim"] = lazimStatus
                }
            }
            for key in ["qalqalah", "gemination", "word"] {
                if let block = ctx[key] as? [String: Any],
                   let status = block["status"] as? String {
                    map[key] = status
                }
            }
        }
        self.statuses = map
    }

    /// "validated" | "experimental" | "unverified" | "off".
    /// check: a site class, or "madd", "lazim", "qalqalah", "gemination", "word".
    public func status(of check: String) -> String {
        statuses[check] ?? "off"
    }
}

import Foundation
import NoorCommon
import NoorModel

/// Sends user feedback to Supabase (`feedback` insert only, Task 023).
public protocol FeedbackSender: Sendable {
    func send(_ feedback: FeedbackInput) async throws
}

public struct SupabaseFeedbackSender: FeedbackSender {
    private let supabaseURL: String
    private let publishableKey: String
    private let appVersion: String
    private let urlSession: URLSession

    public init(
        supabaseURL: String,
        publishableKey: String,
        appVersion: String,
        urlSession: URLSession = .shared
    ) {
        self.supabaseURL = supabaseURL.hasSuffix("/") ? String(supabaseURL.dropLast()) : supabaseURL
        self.publishableKey = publishableKey
        self.appVersion = appVersion
        self.urlSession = urlSession
    }

    private var isConfigured: Bool {
        !supabaseURL.isEmpty
            && !supabaseURL.contains("YOUR-PROJECT")
            && supabaseURL.hasPrefix("https://")
            && !publishableKey.isEmpty
    }

    public func send(_ feedback: FeedbackInput) async throws {
        guard feedback.isValid else { throw FeedbackError.invalidMessage }
        guard isConfigured else {
            // In local builds without Supabase keys, accept gracefully so the UX can be tested.
            NoorLog.info("Feedback", "Supabase not configured; feedback accepted locally")
            return
        }

        guard let url = URL(string: "\(supabaseURL)/rest/v1/feedback") else {
            throw FeedbackError.notConfigured
        }

        var payload: [String: Any] = [
            "rating": feedback.rating,
            "type": feedback.type.rawValue,
            "area": feedback.area.rawValue,
            "message": feedback.message,
            "page_path": feedback.pagePath,
        ]
        if feedback.includeDeviceInfo {
            let os = ProcessInfo.processInfo.operatingSystemVersion
            payload["device_info"] = [
                "platform": "iOS",
                "osVersion": "\(os.majorVersion).\(os.minorVersion).\(os.patchVersion)",
                "appVersion": appVersion,
            ]
        }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue(publishableKey, forHTTPHeaderField: "apikey")
        request.setValue("return=minimal", forHTTPHeaderField: "Prefer")
        request.httpBody = try JSONSerialization.data(withJSONObject: payload)

        let (_, response) = try await urlSession.data(for: request)
        guard let http = response as? HTTPURLResponse else {
            throw FeedbackError.sendFailed
        }
        if http.statusCode == 429 {
            throw FeedbackError.rateLimited
        }
        guard (200...299).contains(http.statusCode) else {
            throw FeedbackError.sendFailed
        }
    }
}

public actor MockFeedbackSender: FeedbackSender {
    public private(set) var sent: [FeedbackInput] = []

    public init() {}

    public func send(_ feedback: FeedbackInput) async throws {
        guard feedback.isValid else { throw FeedbackError.invalidMessage }
        sent.append(feedback)
    }
}

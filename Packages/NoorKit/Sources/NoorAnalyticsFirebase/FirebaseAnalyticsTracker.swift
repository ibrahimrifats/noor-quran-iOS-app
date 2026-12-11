@preconcurrency import FirebaseAnalytics
@preconcurrency import FirebaseCore
import Foundation
import NoorData
import NoorModel

/// The public Firebase client values for the app (Config/Secrets.xcconfig →
/// Info.plist). They identify the app to Google; they are not secrets
/// (INVARIANTS #5: anything in the binary is public).
public struct FirebaseClientKeys: Sendable, Equatable {
    public let googleAppID: String
    public let gcmSenderID: String
    public let apiKey: String
    public let projectID: String

    public init(googleAppID: String, gcmSenderID: String, apiKey: String, projectID: String) {
        self.googleAppID = googleAppID
        self.gcmSenderID = gcmSenderID
        self.apiKey = apiKey
        self.projectID = projectID
    }

    public static let empty = FirebaseClientKeys(googleAppID: "", gcmSenderID: "", apiKey: "", projectID: "")

    /// False when any value is missing: the app then uses `NoAnalyticsTracker`.
    public var isComplete: Bool {
        ![googleAppID, gcmSenderID, apiKey, projectID].contains { $0.isEmpty }
    }
}

/// `AnalyticsTracker` on Google Analytics for Firebase, built with the
/// `FirebaseAnalyticsCore` product: no advertising identifier (IDFA) and no
/// AdSupport, so no App Tracking Transparency prompt.
///
/// Events logged before `start()` wait in a small buffer, so Firebase can be
/// configured after the first frame without losing the launch's first events.
/// Info.plist sets `FIREBASE_ANALYTICS_COLLECTION_ENABLED` to NO: nothing is
/// collected until `start()` applies the reader's choice.
public final class FirebaseAnalyticsTracker: AnalyticsTracker, @unchecked Sendable {
    // @unchecked: every stored var is read and written under `lock`; the
    // Firebase calls themselves are thread-safe by Google's contract.
    private let lock = NSLock()
    private let keys: FirebaseClientKeys
    private var started = false
    private var enabled: Bool
    private var buffer: [Pending] = []

    static let bufferLimit = 50

    private enum Pending {
        case event(AnalyticsEvent)
        case property(String?, AnalyticsUserProperty)
    }

    public init(keys: FirebaseClientKeys, enabled: Bool) {
        self.keys = keys
        self.enabled = enabled
    }

    /// Configures Firebase once, applies the reader's choice, then sends what
    /// was buffered. Call on the main thread (Firebase requires it), after the
    /// first frame.
    @MainActor
    public func start() {
        guard !lock.withLock({ started }) else { return }
        if FirebaseApp.app() == nil {
            let options = FirebaseOptions(googleAppID: keys.googleAppID, gcmSenderID: keys.gcmSenderID)
            options.apiKey = keys.apiKey
            options.projectID = keys.projectID
            FirebaseApp.configure(options: options)
        }
        // The switch is applied under the lock, so an off tap racing this start
        // can never leave collection on.
        let queued: [Pending] = lock.withLock {
            started = true
            Analytics.setAnalyticsCollectionEnabled(enabled)
            defer { buffer.removeAll() }
            return enabled ? buffer : []
        }
        queued.forEach(send)
    }

    public func log(_ event: AnalyticsEvent) {
        enqueueOrSend(.event(event))
    }

    public func setUserProperty(_ value: String?, for property: AnalyticsUserProperty) {
        enqueueOrSend(.property(value, property))
    }

    public func setEnabled(_ enabled: Bool) {
        lock.withLock {
            self.enabled = enabled
            if !enabled { buffer.removeAll() }
            if started { Analytics.setAnalyticsCollectionEnabled(enabled) }
        }
    }

    private func enqueueOrSend(_ item: Pending) {
        let sendNow: Bool = lock.withLock {
            guard enabled else { return false }
            guard started else {
                if buffer.count < Self.bufferLimit { buffer.append(item) }
                return false
            }
            return true
        }
        if sendNow { send(item) }
    }

    private func send(_ item: Pending) {
        switch item {
        case let .event(event):
            Analytics.logEvent(event.name, parameters: Self.firebaseParameters(event.parameters))
        case let .property(value, property):
            // GA4 user-property values are limited to 36 characters.
            Analytics.setUserProperty(value.map { String($0.prefix(36)) }, forName: property.rawValue)
        }
    }

    static func firebaseParameters(_ parameters: [String: AnalyticsValue]) -> [String: Any]? {
        guard !parameters.isEmpty else { return nil }
        return parameters.mapValues { value -> Any in
            switch value {
            case let .string(text): return text
            case let .int(number): return NSNumber(value: number)
            }
        }
    }
}

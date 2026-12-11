import Foundation
import NoorModel

/// Sends anonymous usage events (the shared catalog in `AnalyticsEvent`).
///
/// Contract:
/// - Never blocks and never fails: a call is fire-and-forget, safe from any
///   thread, and does nothing while disabled or offline-and-full.
/// - While disabled nothing is recorded or sent, and nothing queued earlier
///   is sent later (the reader's off switch in Profile).
/// - Only what the privacy policy lists (INVARIANTS #4).
public protocol AnalyticsTracker: Sendable {
    func log(_ event: AnalyticsEvent)
    /// nil clears the property.
    func setUserProperty(_ value: String?, for property: AnalyticsUserProperty)
    func setEnabled(_ enabled: Bool)
}

/// Sends nothing: debug builds, builds without Firebase keys, previews.
public struct NoAnalyticsTracker: AnalyticsTracker {
    public init() {}
    public func log(_ event: AnalyticsEvent) {}
    public func setUserProperty(_ value: String?, for property: AnalyticsUserProperty) {}
    public func setEnabled(_ enabled: Bool) {}
}

/// Records events in memory, for tests. Honours `setEnabled` like the real one.
public final class InMemoryAnalyticsTracker: AnalyticsTracker, @unchecked Sendable {
    // @unchecked: every stored property is read and written under `lock`.
    private let lock = NSLock()
    private var _events: [AnalyticsEvent] = []
    private var _properties: [AnalyticsUserProperty: String] = [:]
    private var _enabled: Bool

    public init(enabled: Bool = true) {
        _enabled = enabled
    }

    public var events: [AnalyticsEvent] { lock.withLock { _events } }
    public var names: [String] { events.map(\.name) }
    public var properties: [AnalyticsUserProperty: String] { lock.withLock { _properties } }
    public var isEnabled: Bool { lock.withLock { _enabled } }

    public func log(_ event: AnalyticsEvent) {
        lock.withLock {
            guard _enabled else { return }
            _events.append(event)
        }
    }

    public func setUserProperty(_ value: String?, for property: AnalyticsUserProperty) {
        lock.withLock {
            guard _enabled else { return }
            _properties[property] = value
        }
    }

    public func setEnabled(_ enabled: Bool) {
        lock.withLock { _enabled = enabled }
    }
}

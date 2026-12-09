import Foundation
import NoorModel

/// Whether the system lets the app show reminders.
public enum ReminderAuthorization: Sendable, Equatable {
    case notDetermined
    case allowed
    case denied
}

/// One local notification. Either repeats daily at `hour:minute`, or fires
/// once on `date` at `hour:minute` (Verse of the Day, one per day).
public struct ReminderRequest: Sendable, Equatable, Identifiable {
    public let id: String
    public let title: String
    public let body: String
    public let hour: Int
    public let minute: Int
    /// Year, month and day of a one-off reminder; nil when it repeats daily.
    public let date: DateComponents?
    /// The ayah a tap opens, if any.
    public let ayah: AyahRef?

    public var repeatsDaily: Bool { date == nil }

    public init(
        id: String,
        title: String,
        body: String,
        hour: Int,
        minute: Int,
        date: DateComponents? = nil,
        ayah: AyahRef? = nil
    ) {
        self.id = id
        self.title = title
        self.body = body
        self.hour = hour
        self.minute = minute
        self.date = date
        self.ayah = ayah
    }
}

/// Schedules the app's local reminders. Nothing leaves the device.
public protocol ReminderScheduler: Sendable {
    func authorization() async -> ReminderAuthorization
    /// Shows the system prompt the first time; later calls return the stored answer.
    func requestAuthorization() async -> ReminderAuthorization
    /// Removes every reminder this app scheduled and adds `requests`. Idempotent.
    func replaceAll(with requests: [ReminderRequest]) async
}

/// In-memory scheduler for tests and previews.
public actor InMemoryReminderScheduler: ReminderScheduler {
    public private(set) var scheduled: [ReminderRequest] = []
    public private(set) var promptCount = 0
    private var state: ReminderAuthorization
    private let answer: ReminderAuthorization

    public init(state: ReminderAuthorization = .notDetermined, answer: ReminderAuthorization = .allowed) {
        self.state = state
        self.answer = answer
    }

    public func authorization() async -> ReminderAuthorization { state }

    public func requestAuthorization() async -> ReminderAuthorization {
        if state == .notDetermined {
            promptCount += 1
            state = answer
        }
        return state
    }

    public func replaceAll(with requests: [ReminderRequest]) async {
        scheduled = requests
    }
}

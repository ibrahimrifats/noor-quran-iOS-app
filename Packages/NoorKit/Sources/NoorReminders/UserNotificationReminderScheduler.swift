import Foundation
import NoorData
import NoorModel
@preconcurrency import UserNotifications

/// `ReminderScheduler` on top of `UNUserNotificationCenter`. Everything is
/// scheduled on the device; nothing is sent to a server (INVARIANTS #4).
///
/// It is also the center's delegate, so reminders show as banners while the
/// app is open and a tap on a Verse of the Day reaches the app as `taps`.
public final class UserNotificationReminderScheduler: NSObject, ReminderScheduler, UNUserNotificationCenterDelegate, @unchecked Sendable {
    // @unchecked: the only stored state is the center (thread-safe by Apple's
    // contract) and the stream continuation (Sendable); neither is mutated after init.
    private let center: UNUserNotificationCenter
    private let tapContinuation: AsyncStream<ReminderTap>.Continuation

    /// Reminders the reader tapped, with the ayah each opens. One consumer: the root view.
    public let taps: AsyncStream<ReminderTap>

    static let surahKey = "noor.surah"
    static let ayahKey = "noor.ayah"
    static let kindKey = "noor.kind"
    static let idPrefix = "noor.reminder."

    public init(center: UNUserNotificationCenter = .current()) {
        self.center = center
        let (stream, continuation) = AsyncStream.makeStream(of: ReminderTap.self, bufferingPolicy: .bufferingNewest(1))
        self.taps = stream
        self.tapContinuation = continuation
        super.init()
    }

    /// Call once at launch, before the app finishes launching, so a tap that
    /// launched the app is not lost.
    public func becomeDelegate() {
        center.delegate = self
    }

    public func authorization() async -> ReminderAuthorization {
        Self.map(await center.notificationSettings().authorizationStatus)
    }

    public func requestAuthorization() async -> ReminderAuthorization {
        let current = await authorization()
        guard current == .notDetermined else { return current }
        _ = try? await center.requestAuthorization(options: [.alert, .sound, .badge])
        return await authorization()
    }

    public func replaceAll(with requests: [ReminderRequest]) async {
        let pending = await center.pendingNotificationRequests()
        let ours = pending.map(\.identifier).filter { $0.hasPrefix(Self.idPrefix) }
        center.removePendingNotificationRequests(withIdentifiers: ours)
        guard !requests.isEmpty, await authorization() == .allowed else { return }
        for request in requests {
            try? await center.add(Self.notification(for: request))
        }
    }

    // MARK: Delegate

    public func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification
    ) async -> UNNotificationPresentationOptions {
        [.banner, .sound, .list]
    }

    public func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        didReceive response: UNNotificationResponse
    ) async {
        let info = response.notification.request.content.userInfo
        if let surah = info[Self.surahKey] as? Int,
           let ayah = info[Self.ayahKey] as? Int,
           let ref = AyahRef(surah: surah, ayah: ayah) {
            let kind = (info[Self.kindKey] as? String).flatMap(ReminderKind.init(rawValue:))
            tapContinuation.yield(ReminderTap(ayah: ref, kind: kind))
        }
    }

    // MARK: Mapping

    static func notification(for request: ReminderRequest) -> UNNotificationRequest {
        let content = UNMutableNotificationContent()
        content.title = request.title
        content.body = request.body
        content.sound = .default
        var info: [String: Any] = [:]
        if let ayah = request.ayah {
            info[surahKey] = ayah.surah
            info[ayahKey] = ayah.ayah
        }
        if let kind = request.kind {
            info[kindKey] = kind.rawValue
        }
        content.userInfo = info
        // Each reminder its own thread, so the two night reminders show as two banners.
        content.threadIdentifier = request.kind?.rawValue ?? request.id
        var when = request.date ?? DateComponents()
        when.hour = request.hour
        when.minute = request.minute
        let trigger = UNCalendarNotificationTrigger(dateMatching: when, repeats: request.repeatsDaily)
        return UNNotificationRequest(identifier: request.id, content: content, trigger: trigger)
    }

    static func map(_ status: UNAuthorizationStatus) -> ReminderAuthorization {
        switch status {
        case .notDetermined: .notDetermined
        case .denied: .denied
        default: .allowed // authorized, provisional, ephemeral
        }
    }
}

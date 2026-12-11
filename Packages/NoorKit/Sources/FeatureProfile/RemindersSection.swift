import Foundation
import NoorData
import NoorDesign
import NoorI18n
import NoorModel
import Observation
import SwiftUI

/// The reminders the reader can change after onboarding: daily reminder and
/// its time, Verse of the Day, and the two 9 PM night-surah reminders.
@Observable
@MainActor
public final class RemindersSettingsModel {
    public private(set) var plan = ReminderPlan()
    /// True when iOS has notifications turned off for the app; toggles stay off.
    public private(set) var isDenied = false

    private let profiles: any ReaderProfileStore
    private let scheduler: any ReminderScheduler
    private let analytics: any AnalyticsTracker
    /// Reschedules every reminder from the saved plan (`AppContainer.refreshReminders`).
    private let reschedule: @MainActor () async -> Void

    public init(
        profiles: any ReaderProfileStore,
        scheduler: any ReminderScheduler,
        analytics: any AnalyticsTracker = NoAnalyticsTracker(),
        reschedule: @escaping @MainActor () async -> Void
    ) {
        self.profiles = profiles
        self.scheduler = scheduler
        self.analytics = analytics
        self.reschedule = reschedule
    }

    public func load() async {
        plan = await profiles.current().reminders
        isDenied = await scheduler.authorization() == .denied
    }

    public func setOn(_ on: Bool, for kind: ReminderKind) async {
        // Permission is asked here, when the reader turns a reminder on (INVARIANTS #4).
        if on, !(await ensurePermission()) { return }
        var updated = plan
        switch kind {
        case .daily: updated.dailyReminderOn = on
        case .verse: updated.verseOfDayOn = on
        case .nightMulk, .nightQuls: updated.nightSurahsOn = on
        }
        await save(updated)
        analytics.log(.reminderToggle(kind: kind, on: on))
    }

    public func setTime(_ date: Date, calendar: Calendar = .current) async {
        let parts = calendar.dateComponents([.hour, .minute], from: date)
        var updated = plan
        updated.hour = min(max(parts.hour ?? ReminderPlan.defaultHour, 0), 23)
        updated.minute = min(max(parts.minute ?? ReminderPlan.defaultMinute, 0), 59)
        await save(updated)
    }

    /// The daily reminder's time as a date today, for the time picker.
    public func time(calendar: Calendar = .current) -> Date {
        calendar.date(bySettingHour: plan.hour, minute: plan.minute, second: 0, of: Date()) ?? Date()
    }

    private func ensurePermission() async -> Bool {
        switch await scheduler.authorization() {
        case .allowed:
            return true
        case .denied:
            isDenied = true
            return false
        case .notDetermined:
            let result = await scheduler.requestAuthorization()
            analytics.log(.notificationPermission(allowed: result == .allowed, source: .profile))
            isDenied = result == .denied
            return result == .allowed
        }
    }

    private func save(_ updated: ReminderPlan) async {
        var profile = await profiles.current()
        profile.reminders = updated
        await profiles.save(profile)
        plan = updated
        await reschedule()
    }
}

/// Profile's Reminders section.
struct RemindersSection: View {
    let model: RemindersSettingsModel

    var body: some View {
        Section {
            Toggle(L10n.text(.remindersDaily), isOn: binding(for: .daily, \.dailyReminderOn))
            if model.plan.dailyReminderOn {
                DatePicker(
                    L10n.text(.remindersTime),
                    selection: Binding(
                        get: { model.time() },
                        set: { date in Task { await model.setTime(date) } }
                    ),
                    displayedComponents: .hourAndMinute
                )
            }
            Toggle(L10n.text(.remindersVerseOfDay), isOn: binding(for: .verse, \.verseOfDayOn))
            VStack(alignment: .leading, spacing: 4) {
                Toggle(L10n.text(.remindersNight), isOn: binding(for: .nightMulk, \.nightSurahsOn))
                Text(L10n.text(.remindersNightBody))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .padding(.vertical, 2)
        } header: {
            Text(L10n.text(.remindersTitle))
        } footer: {
            if model.isDenied {
                Text(L10n.text(.remindersDenied))
            }
        }
        .tint(NoorTheme.accent)
        .task { await model.load() }
    }

    private func binding(for kind: ReminderKind, _ keyPath: KeyPath<ReminderPlan, Bool>) -> Binding<Bool> {
        Binding(
            get: { model.plan[keyPath: keyPath] },
            set: { on in Task { await model.setOn(on, for: kind) } }
        )
    }
}

#Preview {
    List {
        RemindersSection(model: RemindersSettingsModel(
            profiles: InMemoryReaderProfileStore(),
            scheduler: InMemoryReminderScheduler(),
            reschedule: {}
        ))
    }
}

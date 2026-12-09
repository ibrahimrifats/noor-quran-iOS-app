import Foundation
import NoorModel

/// Localized notification text. The app fills these in from NoorI18n, which
/// NoorData cannot import (core never depends on UI text).
public struct ReminderTexts: Sendable {
    public let dailyTitle: String
    /// Body of the daily reminder, given the daily goal in minutes.
    public let dailyBody: @Sendable (Int) -> String
    public let verseTitle: String
    /// Body of a Verse of the Day, given the surah name and "surah:ayah".
    public let verseBody: @Sendable (_ surahName: String, _ ref: String) -> String

    public init(
        dailyTitle: String,
        dailyBody: @escaping @Sendable (Int) -> String,
        verseTitle: String,
        verseBody: @escaping @Sendable (_ surahName: String, _ ref: String) -> String
    ) {
        self.dailyTitle = dailyTitle
        self.dailyBody = dailyBody
        self.verseTitle = verseTitle
        self.verseBody = verseBody
    }
}

/// Turns a `ReminderPlan` into the exact notifications to schedule. Pure, so
/// it is tested without the notification center.
public enum ReminderPlanner {
    public static let dailyID = "noor.reminder.daily"
    public static let versePrefix = "noor.reminder.verse."
    /// iOS keeps at most 64 pending notifications per app; 30 verses + 1 daily stays well under.
    public static let defaultDays = 30

    public static func requests(
        plan: ReminderPlan,
        dailyMinutes: Int,
        from now: Date,
        calendar: Calendar,
        surahs: [Surah],
        texts: ReminderTexts,
        days: Int = defaultDays
    ) -> [ReminderRequest] {
        var result: [ReminderRequest] = []
        if plan.dailyReminderOn {
            result.append(ReminderRequest(
                id: dailyID,
                title: texts.dailyTitle,
                body: texts.dailyBody(dailyMinutes),
                hour: plan.hour,
                minute: plan.minute
            ))
        }
        guard plan.verseOfDayOn, days > 0 else { return result }

        let names = Dictionary(surahs.map { ($0.number, $0.nameTransliterated) }, uniquingKeysWith: { first, _ in first })
        let today = calendar.startOfDay(for: now)
        let firstDay = isPast(hour: plan.hour, minute: plan.minute, on: now, calendar: calendar) ? 1 : 0
        let startIndex = VerseOfTheDay.dayIndex(for: today, calendar: calendar)

        for offset in firstDay..<(firstDay + days) {
            guard let day = calendar.date(byAdding: .day, value: offset, to: today),
                  let ayah = VerseOfTheDay.ayah(forDay: startIndex + offset, surahs: surahs) else { continue }
            let parts = calendar.dateComponents([.year, .month, .day], from: day)
            let name = names[ayah.surah] ?? String(ayah.surah)
            result.append(ReminderRequest(
                id: versePrefix + isoDay(parts),
                title: texts.verseTitle,
                body: texts.verseBody(name, ayah.description),
                hour: plan.hour,
                minute: plan.minute,
                date: parts,
                ayah: ayah
            ))
        }
        return result
    }

    /// True when today's `hour:minute` has already gone by, so today's verse would never fire.
    static func isPast(hour: Int, minute: Int, on now: Date, calendar: Calendar) -> Bool {
        let parts = calendar.dateComponents([.hour, .minute], from: now)
        let nowMinutes = (parts.hour ?? 0) * 60 + (parts.minute ?? 0)
        return nowMinutes >= hour * 60 + minute
    }

    static func isoDay(_ parts: DateComponents) -> String {
        String(format: "%04ld-%02ld-%02ld", parts.year ?? 0, parts.month ?? 0, parts.day ?? 0)
    }
}

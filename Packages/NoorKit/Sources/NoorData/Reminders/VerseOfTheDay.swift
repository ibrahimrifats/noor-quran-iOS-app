import Foundation
import NoorModel

/// Picks the Verse of the Day with a fixed rule, so it works offline and is the
/// same for every reader on the same local day:
///
///     index = splitmix64(days since 2026-01-01) mod 6236
///
/// The index is then mapped to surah:ayah through the ayah counts. Every ayah
/// is equally likely, and the rule needs no server and no stored state.
public enum VerseOfTheDay {
    /// Day 0 of the rule. Changing it changes every reader's verse.
    static let epoch = DateComponents(year: 2026, month: 1, day: 1)

    /// Whole days from the epoch to `date`, in the calendar's time zone. Can be negative.
    public static func dayIndex(for date: Date, calendar: Calendar) -> Int {
        guard let start = calendar.date(from: epoch) else { return 0 }
        let from = calendar.startOfDay(for: start)
        let to = calendar.startOfDay(for: date)
        return calendar.dateComponents([.day], from: from, to: to).day ?? 0
    }

    /// The ayah for the local day that contains `date`. nil only when `surahs` is empty.
    public static func ayah(for date: Date, calendar: Calendar, surahs: [Surah]) -> AyahRef? {
        ayah(forDay: dayIndex(for: date, calendar: calendar), surahs: surahs)
    }

    /// O(114) walk over the ayah counts; no allocation besides the sort.
    public static func ayah(forDay day: Int, surahs: [Surah]) -> AyahRef? {
        let ordered = surahs.sorted { $0.number < $1.number }
        let total = ordered.reduce(0) { $0 + max($1.ayahCount, 0) }
        guard total > 0 else { return nil }
        var remaining = Int(splitmix64(UInt64(bitPattern: Int64(day))) % UInt64(total))
        for surah in ordered where surah.ayahCount > 0 {
            if remaining < surah.ayahCount {
                return AyahRef(surah: surah.number, ayah: remaining + 1)
            }
            remaining -= surah.ayahCount
        }
        return nil
    }

    /// A small, well-mixed hash (Steele, Lea, Flood 2014). Consecutive days land
    /// far apart, so the reader doesn't get neighbouring ayat on neighbouring days.
    static func splitmix64(_ seed: UInt64) -> UInt64 {
        var z = seed &+ 0x9E37_79B9_7F4A_7C15
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }
}

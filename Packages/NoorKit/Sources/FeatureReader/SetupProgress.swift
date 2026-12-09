import Foundation

/// What the bar shows while the AI model downloads (about 55 MB). A port of
/// the web's `lib/pronunciation/setup-progress.ts`, so both apps feel the same:
///
///     intro    → 0–20 % fills in 3 s, so the tap feels answered at once
///     download → the real download fills the other 80 %: intro + real × 0.8
///     creep    → between two real updates the bar inches on, 5 points at most,
///                so a slow network never looks frozen
///
/// Honest by construction: 100 % only when the real download is complete,
/// the creep never runs more than a few points ahead, and (in the tracker)
/// the bar never moves backwards.
enum SetupProgress {
    static let introShare = 20.0
    static let introDuration: TimeInterval = 3
    static let creepPerSecond = 0.6
    static let creepMax = 5.0
    static let ceiling = 99.0

    /// - Parameters:
    ///   - realPercent: the real download progress, 0–100
    ///   - elapsed: time since the download started
    ///   - idle: time since the real progress last changed
    static func displayedPercent(realPercent: Double, elapsed: TimeInterval, idle: TimeInterval) -> Int {
        let real = min(100, max(0, realPercent))
        if real >= 100 { return 100 }
        let intro = introShare * min(1, max(0, elapsed) / introDuration)
        let download = real * ((100 - introShare) / 100)
        // The creep starts once the intro is done, so the two never add up to a jump.
        let creep = intro < introShare ? 0 : min(creepMax, max(0, idle) * creepPerSecond)
        return Int(min(ceiling, intro + download + creep).rounded())
    }
}

/// Remembers when the download started, when the real value last moved and
/// the highest value shown. A plain class (not observed): the view reads it
/// on each timeline tick, and its changes must not trigger extra renders.
final class SetupProgressTracker {
    private var startedAt: Date?
    private var lastReal = -1.0
    private var lastChangeAt = Date.distantPast
    private var highest = 0

    /// The percent to show at `now` for the real fraction `real` (0…1).
    func percent(real: Double, now: Date) -> Int {
        let started = startedAt ?? now
        startedAt = started
        let realPercent = real * 100
        if realPercent != lastReal {
            lastReal = realPercent
            lastChangeAt = now
        }
        let shown = SetupProgress.displayedPercent(
            realPercent: realPercent,
            elapsed: now.timeIntervalSince(started),
            idle: now.timeIntervalSince(lastChangeAt)
        )
        // Never move backwards, even if the real progress dips or restarts.
        highest = max(highest, shown)
        return highest
    }
}

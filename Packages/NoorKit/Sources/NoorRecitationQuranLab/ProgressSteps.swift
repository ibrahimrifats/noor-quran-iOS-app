import os

/// Lets a download progress value through only when it moved forward by at
/// least `step` (or reached the end). The SDK reports per chunk, from any
/// thread; without this every chunk would queue its own main-actor task,
/// and those tasks may run out of order, making the bar jump backwards.
final class ProgressSteps: Sendable {
    private let step: Double
    private let last = OSAllocatedUnfairLock<Double>(initialState: -1)

    init(step: Double = 0.01) {
        self.step = step
    }

    /// True when `fraction` should be shown; never true for a smaller value
    /// than one already let through.
    func advance(to fraction: Double) -> Bool {
        last.withLock { last in
            guard fraction >= 1 ? fraction > last : fraction >= last + step else { return false }
            last = fraction
            return true
        }
    }
}

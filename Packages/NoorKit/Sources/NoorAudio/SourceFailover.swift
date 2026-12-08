import NoorCommon

/// The slice of a media player that failover drives (AVPlayer in the app, a fake in tests).
@MainActor
public protocol FailoverPlayer: AnyObject {
    func load(_ url: String)
}

/// Plays from the first of several sources (EveryAyah, then our server) and
/// moves to the next when one fails. A port of the web's
/// apps/web/src/components/reader/audio/source-failover.ts, same rules:
///
/// - a source errors (DNS, 404, server error): the player calls `sourceFailed()`
/// - a source hangs (connects, sends nothing): a deadline of `startTimeout`
///   catches it, armed only while a next source exists, so the last source
///   may take as long as it needs
/// - the OS refusing playback (an interruption) is not a source fault: the
///   player simply never reports an error for it, so no failover happens
@MainActor
public final class SourceFailover {
    private weak var player: (any FailoverPlayer)?
    private let startTimeout: Duration
    private let onSourceChanged: (Int) -> Void
    private let onExhausted: () -> Void

    private var sources: [String] = []
    private var index = 0
    private var deadline: Task<Void, Never>?

    public init(
        player: any FailoverPlayer,
        startTimeout: Duration,
        onSourceChanged: @escaping (Int) -> Void = { _ in },
        onExhausted: @escaping () -> Void
    ) {
        self.player = player
        self.startTimeout = startTimeout
        self.onSourceChanged = onSourceChanged
        self.onExhausted = onExhausted
    }

    public func play(_ urls: [String]) {
        sources = urls
        index = 0
        load()
    }

    public func stop() {
        clearDeadline()
        sources = []
    }

    /// The player started making sound: the current source works.
    public func playbackStarted() {
        clearDeadline()
    }

    /// The player could not load the current source.
    public func sourceFailed() {
        next()
    }

    private func load() {
        clearDeadline()
        guard !sources.isEmpty else { return }
        onSourceChanged(index)
        player?.load(sources[index])
        guard index < sources.count - 1 else { return }

        let attempt = index
        deadline = Task { [weak self, startTimeout] in
            try? await Task.sleep(for: startTimeout)
            guard !Task.isCancelled, let self, self.index == attempt else { return }
            NoorLog.info("Audio", "source \(attempt + 1) did not start in time")
            self.next()
        }
    }

    private func next() {
        guard !sources.isEmpty else { return }
        guard index < sources.count - 1 else {
            clearDeadline()
            sources = []
            onExhausted()
            return
        }
        index += 1
        load()
    }

    private func clearDeadline() {
        deadline?.cancel()
        deadline = nil
    }
}

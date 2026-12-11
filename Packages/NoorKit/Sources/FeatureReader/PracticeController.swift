import AVFoundation
import Foundation
import NoorData
import NoorModel
import NoorRecitation
import Observation

public enum PracticePhase: Equatable, Sendable {
    case idle
    /// The model is getting ready. `progress` is the real download fraction
    /// (0…1), or nil while nothing is downloading (opening a model on disk).
    case preparing(progress: Double?)
    case listening
    case checking
    case ended
    case permissionDenied
    case failed(RecitationFailure)
}

/// Drives `PronunciationEngine` for Read with AI and Memorize modes (Task 025).
/// Requests microphone permission only when the reader explicitly starts a take
/// (`INVARIANTS #4`). Audio never leaves the device.
@Observable
@MainActor
public final class PracticeController {
    public private(set) var phase: PracticePhase = .idle
    public private(set) var heardText: String = ""
    public private(set) var checks: [RecitationCheck] = []
    public private(set) var checkTokens: [String] = []
    public private(set) var checkedAyah: Int?
    public private(set) var didReceiveChecks = false

    private let engine: any PronunciationEngine
    private let activity: (any ActivityStore)?
    private let analytics: any AnalyticsTracker
    private let requestMicPermission: @Sendable () async -> Bool
    private var listenTask: Task<Void, Never>?
    /// The take being measured, so its end is reported exactly once.
    @ObservationIgnored private var openTake: OpenTake?
    @ObservationIgnored private var micAskedOnce = false

    private struct OpenTake {
        let surah: Int
        let mode: ReaderMode
        let startedAt: ContinuousClock.Instant
    }

    public init(
        engine: any PronunciationEngine,
        activity: (any ActivityStore)? = nil,
        analytics: any AnalyticsTracker = NoAnalyticsTracker(),
        requestMicPermission: @escaping @Sendable () async -> Bool = {
            await AVAudioApplication.requestRecordPermission()
        }
    ) {
        self.engine = engine
        self.activity = activity
        self.analytics = analytics
        self.requestMicPermission = requestMicPermission
    }

    public func start(
        surah: Int,
        ayahNumbers: [Int],
        mode: ReaderMode = .ai,
        showUnvalidatedChecks: Bool = false
    ) async {
        let granted = await requestMicPermission()
        // Once per screen: later takes return the stored answer, which tells nothing new.
        if !micAskedOnce {
            micAskedOnce = true
            analytics.log(.micPermission(granted: granted))
        }
        guard granted else {
            phase = .permissionDenied
            return
        }

        if !engine.isReady {
            phase = .preparing(progress: nil)
            let downloadStart = ContinuousClock.now
            analytics.log(.modelDownload(status: .start, durationSeconds: nil))
            do {
                try await engine.prepare { [weak self] progress in
                    Task { @MainActor in
                        self?.showDownload(progress)
                    }
                }
                analytics.log(.modelDownload(status: .success, durationSeconds: Self.seconds(since: downloadStart)))
            } catch {
                analytics.log(.modelDownload(status: .fail, durationSeconds: Self.seconds(since: downloadStart)))
                phase = .failed(.modelUnavailable)
                return
            }
        }

        heardText = ""
        checks = []
        checkTokens = []
        didReceiveChecks = false
        checkedAyah = ayahNumbers.count == 1 ? ayahNumbers.first : nil

        closeTake(.cancelled)
        openTake = OpenTake(surah: surah, mode: mode, startedAt: .now)
        analytics.log(.practiceStart(surah: surah, mode: mode))

        let refs = ayahNumbers.compactMap { AyahRef(surah: surah, ayah: $0) }
        let options = RecitationOptions(showsUnvalidatedChecks: showUnvalidatedChecks)
        let stream = engine.start(refs, options: options)
        listenTask?.cancel()
        // `self` stays weak across the loop so a controller whose screen is
        // gone is never kept alive by a take that is still streaming.
        listenTask = Task { [weak self] in
            for await event in stream {
                guard let self, !Task.isCancelled else { return }
                switch event {
                case .listening:
                    self.phase = .listening
                case let .heard(text, _):
                    self.heardText = text
                case .checking:
                    self.phase = .checking
                case let .checks(list, tokens):
                    self.checks = list
                    self.checkTokens = tokens
                    self.didReceiveChecks = true
                case .ended:
                    self.phase = .ended
                    self.closeTake(.ended)
                    if let activity = self.activity {
                        await activity.record(ActivityEvent(surah: surah, ayatCount: ayahNumbers.count, minutes: 1, isPractice: true))
                    }
                case let .failed(reason):
                    self.phase = .failed(reason)
                    self.closeTake(.failed(reason: Self.code(for: reason)))
                }
            }
        }
    }

    /// Moves the download bar forward only: hops to the main actor may land
    /// out of order, and a bar that jumps back reads as a broken download.
    func showDownload(_ progress: Double) {
        guard case let .preparing(current) = phase else { return }
        let clamped = min(max(progress, 0), 1)
        if let current, clamped <= current { return }
        phase = .preparing(progress: clamped)
    }

    public func stop() {
        engine.stop()
    }

    public func reset() {
        closeTake(.cancelled)
        listenTask?.cancel()
        listenTask = nil
        engine.cancel()
        heardText = ""
        checks = []
        checkTokens = []
        checkedAyah = nil
        didReceiveChecks = false
        phase = .idle
    }

    // MARK: Analytics

    private func closeTake(_ result: PracticeResult) {
        guard let take = openTake else { return }
        openTake = nil
        analytics.log(.practiceEnd(
            surah: take.surah,
            mode: take.mode,
            result: result,
            checksCount: checks.count,
            durationSeconds: Self.seconds(since: take.startedAt)
        ))
    }

    private static func seconds(since start: ContinuousClock.Instant) -> Int {
        Int((ContinuousClock.now - start).components.seconds)
    }

    /// A fixed code per failure: analytics never carries an error message.
    static func code(for failure: RecitationFailure) -> String {
        switch failure {
        case .microphoneDenied: "microphone_denied"
        case .modelUnavailable: "model_unavailable"
        case .deviceUnsupported: "device_unsupported"
        case .unknown: "unknown"
        }
    }
}

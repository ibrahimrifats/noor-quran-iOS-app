import AVFoundation
import Foundation
import NoorData
import NoorModel
import NoorRecitation
import Observation

public enum PracticePhase: Equatable, Sendable {
    case idle
    case preparing(progress: Double)
    case listening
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

    private let engine: any PronunciationEngine
    private let activity: (any ActivityStore)?
    private let requestMicPermission: @Sendable () async -> Bool
    private var listenTask: Task<Void, Never>?

    public init(
        engine: any PronunciationEngine,
        activity: (any ActivityStore)? = nil,
        requestMicPermission: @escaping @Sendable () async -> Bool = {
            await AVAudioApplication.requestRecordPermission()
        }
    ) {
        self.engine = engine
        self.activity = activity
        self.requestMicPermission = requestMicPermission
    }

    public func start(surah: Int, ayahNumbers: [Int]) async {
        let granted = await requestMicPermission()
        guard granted else {
            phase = .permissionDenied
            return
        }

        if !engine.isReady {
            phase = .preparing(progress: 0)
            do {
                try await engine.prepare { [weak self] progress in
                    Task { @MainActor in
                        self?.phase = .preparing(progress: progress)
                    }
                }
            } catch {
                phase = .failed(.modelUnavailable)
                return
            }
        }

        heardText = ""
        let refs = ayahNumbers.compactMap { AyahRef(surah: surah, ayah: $0) }
        let stream = engine.start(refs)
        listenTask?.cancel()
        listenTask = Task { [weak self] in
            guard let self else { return }
            for await event in stream {
                if Task.isCancelled { break }
                switch event {
                case .listening:
                    self.phase = .listening
                case let .heard(text, _):
                    self.heardText = text
                case .ended:
                    self.phase = .ended
                    if let activity = self.activity {
                        await activity.record(ActivityEvent(surah: surah, ayatCount: ayahNumbers.count, minutes: 1, isPractice: true))
                    }
                case let .failed(reason):
                    self.phase = .failed(reason)
                }
            }
        }
    }

    public func stop() {
        engine.stop()
    }

    public func reset() {
        listenTask?.cancel()
        listenTask = nil
        engine.cancel()
        heardText = ""
        phase = .idle
    }
}

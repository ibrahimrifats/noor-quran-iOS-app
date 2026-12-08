import NoorModel

/// Ayah recitation playback. Views use this protocol; the AVPlayer adapter
/// (docs/tasks/010) implements it with `SourceFailover` underneath.
@MainActor
public protocol RecitationAudio: AnyObject {
    var state: PlaybackState { get }
    func play(_ ayah: AyahRef)
    func pause()
    func stop()
}

public enum PlaybackState: Equatable, Sendable {
    case idle
    case loading(AyahRef, sourceIndex: Int)
    case playing(AyahRef, positionMs: Int)
    case paused(AyahRef)
    /// Every source failed: offline, or EveryAyah and our backup are both down.
    case failed(AyahRef)
}

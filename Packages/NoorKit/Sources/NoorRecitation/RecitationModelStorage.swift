/// The on-device AI recitation model as a download the reader manages from
/// Settings, like the web's "AI recitation model" row
/// (apps/web/src/components/settings/offline/offline-settings.tsx).
///
/// A separate port from `PronunciationEngine` so a settings screen can show
/// and manage the download without being able to start a take.
@MainActor
public protocol RecitationModelStorage: AnyObject {
    /// Bytes of the model on this device; 0 when it is not downloaded.
    /// Reads the disk, so it is async and must not run on the main thread.
    func installedBytes() async -> Int64
    /// Downloads and verifies the model (resumable). `progress` gets 0...1.
    func download(progress: @escaping @MainActor (Double) -> Void) async throws
    /// Removes the model from the device. It is not downloaded again on its
    /// own: only by `download` or the next practice session that needs it.
    func remove() async throws
}

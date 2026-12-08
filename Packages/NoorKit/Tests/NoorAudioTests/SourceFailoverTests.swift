import Testing
import NoorModel
@testable import NoorAudio

@MainActor
final class RecordingPlayer: FailoverPlayer {
    var loaded: [String] = []
    func load(_ url: String) { loaded.append(url) }
}

@MainActor
struct SourceFailoverTests {
    let urls = AyahAudioURLs.forAyah(AyahRef(surah: 2, ayah: 255)!, sources: ["https://everyayah.com/data/A", "https://backup.test/A/"])

    @Test func buildsEveryAyahFileNames() {
        #expect(urls == ["https://everyayah.com/data/A/002255.mp3", "https://backup.test/A/002255.mp3"])
    }

    @Test func movesToTheBackupOnError() {
        let player = RecordingPlayer()
        let failover = SourceFailover(player: player, startTimeout: .seconds(60)) {}
        failover.play(urls)
        failover.sourceFailed()
        #expect(player.loaded == urls)
    }

    @Test func movesToTheBackupWhenTheFirstSourceHangs() async throws {
        let player = RecordingPlayer()
        let failover = SourceFailover(player: player, startTimeout: .milliseconds(20)) {}
        failover.play(urls)
        try await Task.sleep(for: .milliseconds(200))
        #expect(player.loaded == urls)
    }

    @Test func aSourceThatStartsIsKept() async throws {
        let player = RecordingPlayer()
        let failover = SourceFailover(player: player, startTimeout: .milliseconds(20)) {}
        failover.play(urls)
        failover.playbackStarted()
        try await Task.sleep(for: .milliseconds(200))
        #expect(player.loaded == [urls[0]])
    }

    @Test func theLastSourceErrorEndsPlayback() {
        let player = RecordingPlayer()
        var exhausted = false
        let failover = SourceFailover(player: player, startTimeout: .seconds(60)) { exhausted = true }
        failover.play(urls)
        failover.sourceFailed()
        failover.sourceFailed()
        #expect(exhausted)
    }
}

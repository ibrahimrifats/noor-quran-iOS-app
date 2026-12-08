import NoorModel

/// Where one ayah's MP3 is, in failover order: {source}/{SSS}{AAA}.mp3, the
/// EveryAyah layout (e.g. 2:255 → …/002255.mp3). Sources come from
/// app-config "audio.sources" (docs/api/mobile-contract.md §4).
public enum AyahAudioURLs {
    public static func fileName(_ ayah: AyahRef) -> String {
        pad3(ayah.surah) + pad3(ayah.ayah) + ".mp3"
    }

    public static func forAyah(_ ayah: AyahRef, sources: [String]) -> [String] {
        sources.map { source in
            var base = source
            while base.hasSuffix("/") { base.removeLast() }
            return "\(base)/\(fileName(ayah))"
        }
    }

    private static func pad3(_ value: Int) -> String {
        let digits = String(value)
        return String(repeating: "0", count: max(0, 3 - digits.count)) + digits
    }
}

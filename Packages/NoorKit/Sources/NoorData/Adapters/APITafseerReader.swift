import Foundation
import NoorCommon
import NoorModel
import NoorNetwork
import NoorStorage

/// Fetches `GET {api.baseUrl}/api/tafseer/{lang}/{slug}` once per surah per
/// language, caches the whole surah under `tafseer/{lang}/{n}.json`, and expands
/// `ayahFrom...ayahTo` ranges so every ayah opens offline after the first load.
public struct APITafseerReader: TafseerReader {
    private let config: any AppConfigSource
    private let http: any HTTPClient
    private let cache: any FileStore

    public init(config: any AppConfigSource, http: any HTTPClient, cache: any FileStore) {
        self.config = config
        self.http = http
        self.cache = cache
    }

    public func forAyah(surah: Surah, ayah: Int, languageCode: String) async throws -> Tafseer? {
        let ranges = try await loadRanges(surah: surah, languageCode: languageCode)
        guard let match = ranges.first(where: { ayah >= $0.ayahFrom && ayah <= $0.ayahTo }) else {
            return nil
        }
        return Tafseer(
            languageCode: match.languageCode,
            sourceName: match.sourceName,
            sourceDescription: match.sourceDescription,
            paragraphs: match.paragraphs,
            ayahFrom: match.ayahFrom,
            ayahTo: match.ayahTo
        )
    }

    private func loadRanges(surah: Surah, languageCode: String) async throws -> [TafseerRangeDTO] {
        let cachePath = "tafseer/\(languageCode)/\(surah.number).json"
        if let cached = try await cache.read(cachePath),
           let decoded = Self.decodeRanges(from: cached.data) {
            return decoded
        }

        let baseURL = await config.current().apiBaseURL
        let trimmedBase = baseURL.hasSuffix("/") ? String(baseURL.dropLast()) : baseURL
        let url = "\(trimmedBase)/api/tafseer/\(languageCode)/\(surah.slug)"

        switch await http.get(HTTPRequest(url: url)) {
        case let .ok(body, etag):
            guard let decoded = Self.decodeRanges(from: body) else {
                NoorLog.debug("Data", "Unexpected tafseer payload for \(languageCode)/\(surah.slug)")
                return []
            }
            try? await cache.write(cachePath, data: body, etag: etag)
            return decoded
        case .notModified:
            return []
        case let .failed(status, reason):
            NoorLog.debug("Data", "Tafseer \(url) failed (\(status.map(String.init) ?? reason))")
            throw DataUnavailable(path: cachePath)
        case let .refused(reason):
            NoorLog.debug("Data", "Tafseer \(url) refused (\(reason))")
            throw DataUnavailable(path: cachePath)
        }
    }

    private static func decodeRanges(from data: Data) -> [TafseerRangeDTO]? {
        let decoder = JSONDecoder()
        if let list = try? decoder.decode([TafseerRangeDTO].self, from: data) {
            return list
        }
        struct Envelope: Decodable {
            let entries: [TafseerRangeDTO]?
            let tafseer: [TafseerRangeDTO]?
            let ranges: [TafseerRangeDTO]?
        }
        if let env = try? decoder.decode(Envelope.self, from: data) {
            return env.entries ?? env.tafseer ?? env.ranges ?? []
        }
        return nil
    }
}

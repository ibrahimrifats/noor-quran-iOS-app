import NoorModel

/// "{supabaseStorage}" in app-config.json: the full copy of every static file.
let supabaseStorageToken = "{supabaseStorage}"

private func trimmingTrailingSlashes(_ url: String) -> String {
    var url = url
    while url.hasSuffix("/") { url.removeLast() }
    return url
}

extension AppConfigDTO {
    /// `supabaseURL` comes from the build config. When it is empty (a contributor
    /// build without keys), the token is dropped and the site's copy is used alone.
    func toModel(supabaseURL: String) -> AppConfig {
        let hosts: [String] = data.baseUrls.compactMap { base in
            if base != supabaseStorageToken { return trimmingTrailingSlashes(base) }
            if supabaseURL.isEmpty { return nil }
            return trimmingTrailingSlashes(supabaseURL) + "/storage/v1/object/public/quran"
        }
        return AppConfig(
            contractVersion: contractVersion,
            dataBaseURLs: hosts,
            apiBaseURL: trimmingTrailingSlashes(api.baseUrl),
            audio: AudioConfig(
                reciter: audio.reciter,
                sources: audio.sources.map(trimmingTrailingSlashes),
                startTimeoutMs: audio.startTimeoutMs
            ),
            minAppVersion: minAppVersion.ios,
            features: features ?? [:]
        )
    }
}

extension SurahDTO {
    func toModel() -> Surah {
        Surah(
            number: number,
            slug: slug,
            nameTransliterated: nameTransliterated,
            nameTranslated: nameTranslated,
            nameArabic: nameArabic,
            ayahCount: ayahCount,
            juz: juz,
            revelationPlace: RevelationPlace(rawValue: revelationPlace) ?? .meccan
        )
    }
}

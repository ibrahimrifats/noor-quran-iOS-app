import Foundation
import NoorAuth
import NoorData
import NoorNetwork
import NoorRecitation
import NoorStorage

/// Composition root: the only place that decides which adapter backs each
/// port (manual dependency injection, no framework, so "where does this come
/// from?" is answered by reading one file). A new data feature is a new
/// port, a new adapter and one line here.
@MainActor
final class AppContainer {
    let storage: StorageAreas
    let appConfig: any AppConfigSource
    let quranFiles: any QuranDataFiles
    let surahs: any SurahCatalog
    let scripture: any ScriptureReader
    let translations: any TranslationCatalog
    let wordByWord: any WordByWordReader
    let settings: any SettingsStore
    let auth: any AuthSession
    /// The mock until the Quran Lab SDK task lands (docs/tasks/026).
    let pronunciation: any PronunciationEngine

    init(secrets: BuildSecrets = .fromInfoPlist()) {
        let webOrigin = secrets.webOrigin.hasSuffix("/") ? String(secrets.webOrigin.dropLast()) : secrets.webOrigin

        // Debug builds may reach the local web app over plain HTTP; release builds never.
        #if DEBUG
        let cleartextHosts: Set<String> = webOrigin.hasPrefix("http://") ? Set([URLComponents(string: webOrigin)?.host].compactMap { $0 }) : []
        #else
        let cleartextHosts: Set<String> = []
        #endif

        let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "0"
        let http = RetryingHTTPClient(inner: URLSessionHTTPClient(policy: URLPolicy(cleartextHosts: cleartextHosts), appVersion: version))

        let files = FileManager.default
        let caches = files.urls(for: .cachesDirectory, in: .userDomainMask)[0]
        let support = files.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        storage = StorageAreas(
            cache: DiskFileStore(root: caches.appendingPathComponent("noor-data")),
            downloads: DiskFileStore(root: support.appendingPathComponent("noor-downloads"))
        )

        appConfig = RemoteAppConfigSource(
            url: "\(webOrigin)/quran/app-config.json",
            supabaseURL: secrets.supabaseURL,
            http: http,
            cache: storage.cache
        )
        quranFiles = CachedQuranDataFiles(
            config: appConfig,
            http: http,
            cache: storage.cache,
            downloads: storage.downloads,
            bundled: BundledQuranFiles.read
        )
        surahs = BundledSurahCatalog()
        scripture = StaticScriptureReader(files: quranFiles)
        translations = StaticTranslationCatalog(files: quranFiles)
        wordByWord = StaticWordByWordReader(files: quranFiles)
        settings = UserDefaultsSettingsStore()
        auth = SupabaseAuthSession(
            supabaseURL: secrets.supabaseURL,
            publishableKey: secrets.supabasePublishableKey
        )
        pronunciation = MockPronunciationEngine()
    }
}

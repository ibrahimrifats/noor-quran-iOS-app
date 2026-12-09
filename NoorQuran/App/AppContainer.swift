import Foundation
import NoorAuth
import NoorData
import NoorNetwork
import NoorRecitation
import NoorRecitationQuranLab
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
    let tafseer: any TafseerReader
    let bookmarks: any BookmarkStore
    let likes: any LikeStore
    let settings: any SettingsStore
    let auth: any AuthSession
    let activity: any ActivityStore
    let ramadan: any RamadanPlanStore
    let feedback: any FeedbackSender
    /// Real Quran Lab TajweedFormer SDK adapter when `QURANLAB_KEY` is configured.
    let pronunciation: any PronunciationEngine
    let quranLabEngine: QuranLabPronunciationEngine?
    /// The AI model as a download in Settings; nil without a Quran Lab key.
    var recitationModel: (any RecitationModelStorage)? { quranLabEngine }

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
        tafseer = APITafseerReader(config: appConfig, http: http, cache: storage.cache)
        bookmarks = UserDefaultsBookmarkStore()
        likes = UserDefaultsLikeStore()
        settings = UserDefaultsSettingsStore()
        auth = SupabaseAuthSession(
            supabaseURL: secrets.supabaseURL,
            publishableKey: secrets.supabasePublishableKey
        )
        activity = UserDefaultsActivityStore()
        ramadan = UserDefaultsRamadanPlanStore()
        feedback = SupabaseFeedbackSender(
            supabaseURL: secrets.supabaseURL,
            publishableKey: secrets.supabasePublishableKey,
            appVersion: version
        )
        if !secrets.quranLabKey.isEmpty {
            let ql = QuranLabPronunciationEngine(key: secrets.quranLabKey)
            ql.prefetchInBackground()
            quranLabEngine = ql
            pronunciation = ql
        } else {
            quranLabEngine = nil
            pronunciation = MockPronunciationEngine()
        }
    }
}

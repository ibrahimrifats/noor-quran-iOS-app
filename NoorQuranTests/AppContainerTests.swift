import Testing
@testable import NoorQuran

@MainActor
struct AppContainerTests {
    private let secrets = BuildSecrets(supabaseURL: "", supabasePublishableKey: "", quranLabKey: "", webOrigin: "https://learnquranwithai.org")

    @Test func wiresTheBundledSurahList() async {
        #expect(await AppContainer(secrets: secrets).surahs.list().count == 114)
    }

    @Test func withoutSupabaseTheSiteServesTheData() async {
        let config = await AppContainer(secrets: secrets).appConfig.current()
        #expect(config.dataBaseURLs == ["https://learnquranwithai.org/quran"])
    }
}

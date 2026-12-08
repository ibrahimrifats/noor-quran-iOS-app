import Testing
@testable import NoorNetwork

struct URLPolicyTests {
    let policy = URLPolicy(cleartextHosts: ["localhost"])

    @Test func allowsHTTPS() {
        #expect(policy.isAllowed("https://learnquranwithai.org/quran/arabic/1.json"))
    }

    @Test func refusesPlainHTTP() {
        #expect(!policy.isAllowed("http://learnquranwithai.org/quran/arabic/1.json"))
    }

    @Test func allowsListedDebugHost() {
        #expect(policy.isAllowed("http://localhost:3000/quran/arabic/1.json"))
    }

    @Test func refusesOtherSchemesAndGarbage() {
        #expect(!policy.isAllowed("file:///etc/hosts"))
        #expect(!policy.isAllowed("javascript:alert(1)"))
        #expect(!policy.isAllowed("not a url"))
    }
}

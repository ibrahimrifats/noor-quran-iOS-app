import Foundation
import NoorRecitationQuranLab
import Testing

struct CalibrationStatusTests {
    @Test func readsFixtureStatusesForDefaultContext() throws {
        let url = try #require(
            Bundle.module.url(forResource: "engine-vectors", withExtension: "json", subdirectory: "Fixtures")
        )
        let data = try Data(contentsOf: url)
        let root = try #require(try JSONSerialization.jsonObject(with: data) as? [String: Any])
        let calText = try #require(root["calibration"] as? String)
        let status = try CalibrationStatus(calibrationJSON: Data(calText.utf8), context: "c16_l128")

        let unverifiedChecks = [
            "vowel_sub", "vowel_del", "vowel_ins",
            "short_to_long", "long_to_short",
            "cons_sub", "cons_del",
            "madd", "qalqalah", "gemination",
        ]
        for check in unverifiedChecks {
            #expect(status.status(of: check) == "unverified", "expected unverified for \(check)")
        }

        #expect(status.status(of: "lazim") == "off")
        #expect(status.status(of: "word") == "off")
        #expect(status.status(of: "insertion") == "off")
        #expect(status.status(of: "nonsense") == "off")
        #expect(status.tokensSHA256 == "66fe6eb81b15506270f9e3c6efb0724cda757cd54326f26ca4bcd6be4f3b2aa4")
    }

    @Test func readsValidatedStatusWhenPresent() throws {
        let json = """
        {
          "tokens_sha256": "abc",
          "contexts": {
            "c16_l128": {
              "sites": { "cons_sub": { "status": "validated" } },
              "madd": { "status": "validated", "cuts": { "lazim": { "status": "experimental" } } },
              "qalqalah": { "status": "validated" },
              "gemination": { "status": "off" }
            }
          }
        }
        """
        let status = try CalibrationStatus(calibrationJSON: Data(json.utf8), context: "c16_l128")
        #expect(status.status(of: "cons_sub") == "validated")
        #expect(status.status(of: "madd") == "validated")
        #expect(status.status(of: "lazim") == "experimental")
        #expect(status.status(of: "qalqalah") == "validated")
        #expect(status.status(of: "gemination") == "off")
        #expect(status.tokensSHA256 == "abc")
    }
}

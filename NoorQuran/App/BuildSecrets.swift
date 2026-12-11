import Foundation
import NoorAnalyticsFirebase

/// Public client keys and the web origin, from Config/App.xcconfig and the
/// git-ignored Config/Secrets.xcconfig (copy Config/Secrets.example.xcconfig),
/// passed through Config/Info.plist. Only public values belong here: the
/// Supabase publishable key and the Quran Lab app key are meant to ship in
/// apps (row-level security, bundle id + App Attest), and so are the Firebase
/// client values (they identify the app to Google). Never a server secret.
struct BuildSecrets {
    let supabaseURL: String
    let supabasePublishableKey: String
    let quranLabKey: String
    let webOrigin: String
    /// Empty by default, so tests and key-less builds send no analytics.
    var firebase: FirebaseClientKeys = .empty

    static func fromInfoPlist(_ bundle: Bundle = .main) -> BuildSecrets {
        func value(_ key: String) -> String {
            (bundle.object(forInfoDictionaryKey: key) as? String)?.trimmingCharacters(in: .whitespaces) ?? ""
        }
        let origin = value("NoorWebOrigin")
        return BuildSecrets(
            supabaseURL: value("NoorSupabaseURL"),
            supabasePublishableKey: value("NoorSupabasePublishableKey"),
            quranLabKey: value("NoorQuranLabKey"),
            webOrigin: origin.isEmpty ? "https://learnquranwithai.org" : origin,
            firebase: FirebaseClientKeys(
                googleAppID: value("NoorFirebaseGoogleAppID"),
                gcmSenderID: value("NoorFirebaseGCMSenderID"),
                apiKey: value("NoorFirebaseAPIKey"),
                projectID: value("NoorFirebaseProjectID")
            )
        )
    }
}

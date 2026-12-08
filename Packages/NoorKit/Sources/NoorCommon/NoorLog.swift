import os

/// The one logging entry point for every module. Filter Console.app or the
/// Xcode console by subsystem `com.noor.quran` and a category ("Data",
/// "HTTP", "Audio") to follow one tap across modules.
///
/// Never log personal data (INVARIANTS: privacy): no emails, tokens, user ids
/// or recitation audio. Messages are marked public because they never hold any.
public enum NoorLog {
    public static func debug(_ category: String, _ message: String) {
        logger(category).debug("\(message, privacy: .public)")
    }

    public static func info(_ category: String, _ message: String) {
        logger(category).info("\(message, privacy: .public)")
    }

    public static func warning(_ category: String, _ message: String) {
        logger(category).warning("\(message, privacy: .public)")
    }

    public static func error(_ category: String, _ message: String) {
        logger(category).error("\(message, privacy: .public)")
    }

    private static func logger(_ category: String) -> Logger {
        Logger(subsystem: "com.noor.quran", category: category)
    }
}

/// Paths come from the contract and from config files the network sends, so
/// they are checked before touching the disk: no "..", no absolute paths, no
/// backslashes, only the characters our data files use (path traversal guard).
enum SafePath {
    private static let allowed = Set("abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789._-/")

    static func check(_ path: String) throws -> String {
        let segments = path.split(separator: "/", omittingEmptySubsequences: false)
        let valid = !path.isEmpty
            && path.allSatisfy { allowed.contains($0) }
            && segments.allSatisfy { !$0.isEmpty && $0 != ".." && $0 != "." }
        guard valid else { throw StorageError.unsafePath(path) }
        return path
    }
}

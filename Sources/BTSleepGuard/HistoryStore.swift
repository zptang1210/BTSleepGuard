import Foundation

/// Reads/clears the plain-text history log that ~/.sleep and ~/.wakeup
/// append to. Deliberately not a structured/JSON store with a fancy list
/// UI — just the raw lines, shown read-only in the log window.
enum HistoryStore {
    static var logURL: URL {
        FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent("Library/Application Support/BTSleepGuard/history.log")
    }

    static func readRawContents() -> String {
        (try? String(contentsOf: logURL, encoding: .utf8)) ?? ""
    }

    static func clear() {
        try? FileManager.default.removeItem(at: logURL)
    }
}

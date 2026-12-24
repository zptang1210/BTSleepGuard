import Foundation

/// Reads/clears the plain-text history log that the sleep/wake scripts
/// append to. Deliberately not a structured/JSON store with a fancy list
/// UI — just the raw lines, shown read-only in the log window.
enum HistoryStore {
    static var logURL: URL { AppFiles.historyLog }

    static func readRawContents() -> String {
        (try? String(contentsOf: logURL, encoding: .utf8)) ?? ""
    }

    static func clear() {
        try? FileManager.default.removeItem(at: logURL)
    }
}

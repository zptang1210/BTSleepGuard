import CryptoKit
import Foundation

/// Clears up after v0.1.0, which kept its scripts in ~/.sleep and ~/.wakeup
/// and had Homebrew's sleepwatcher service run them.
///
/// Those files may just as well be the user's own, so one is only ever
/// deleted if it is byte for byte a script this app once wrote.
///
/// The old scripts must not stay active next to the new ones: both would react
/// to the same sleep, and v0.1.0's way of restoring Bluetooth then leaves it
/// off after waking. Deleting them takes care of that where it's possible; for
/// the rest, AppState removes the `enabled` setting, without which they exit
/// right away.
enum LegacySetup {
    private enum Content {
        case missing
        /// Exactly what this app wrote.
        case ours
        /// Our script with changes someone made to it.
        case oursEdited
        case foreign
    }

    /// SHA-256 of every version of the two scripts that was ever written to
    /// ~/.sleep and ~/.wakeup.
    private static let ourScripts: Set<String> = [
        // v0.1.0
        "1314f2a6c8e219e2c6000bc6da04b20d212ca620d0c7636e2f0910c8cb55594b",
        "b86251f4211b57574430fa5bf246640a8eee15808332f4966ad12bbf875ed4b8",
        // builds from before the scripts moved, with Wi-Fi support (2a1b94b)
        "7a12bad5e5e5ba25a762301200a513030bde3b2fdf6b11cd0dea03c5231a15df",
        "e087c2838fffdc6d9de047b6c73987b726c2ce3721daa639f742ad6c5df399f2",
    ]

    private static func inHome(_ name: String) -> URL {
        FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent(name)
    }
    private static var scripts: [URL] { [inHome(".sleep"), inHome(".wakeup")] }

    private static func content(of url: URL) -> Content {
        guard FileManager.default.fileExists(atPath: url.path) else { return .missing }
        guard let data = try? Data(contentsOf: url) else { return .foreign }
        let hash = SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined()
        if ourScripts.contains(hash) { return .ours }
        let text = String(decoding: data, as: UTF8.self)
        return text.contains("BUNDLE_ID=\(AppIdentifiers.bundleID)") ? .oursEdited : .foreign
    }

    static var isPresent: Bool {
        scripts.contains { [.ours, .oursEdited].contains(content(of: $0)) }
    }

    /// The case only the user can sort out, so the popover tells them.
    static var hasEditedScript: Bool {
        scripts.contains { content(of: $0) == .oursEdited }
    }

    /// Does nothing if v0.1.0 was never set up here.
    static func removeLeftovers() async {
        let contents = scripts.map(content(of:))
        guard contents.contains(.ours) else { return }

        // Homebrew's service exists to run these two files. If there is
        // nothing but our scripts in them, v0.1.0 is what started it.
        // Otherwise the user still needs it.
        if contents.allSatisfy({ $0 == .ours || $0 == .missing }) {
            _ = await DependencyInstaller.runBrew(["services", "stop", "sleepwatcher"])
        }
        for script in scripts where content(of: script) == .ours {
            try? FileManager.default.removeItem(at: script)
        }
        for name in [".bluetooth_prev_state", ".wifi_prev_state"] {
            try? FileManager.default.removeItem(at: inHome(name))
        }
    }
}

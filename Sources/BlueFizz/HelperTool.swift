import Foundation

/// The two command line programs that BlueFizz relies on: blueutil switches
/// Bluetooth, sleepwatcher notices when the Mac goes to sleep and wakes up.
/// Others wrote them. The app brings both along unchanged, see ThirdParty.
///
/// The background service doesn't run them from inside the app but from copies
/// next to its scripts. It still has to find them if the app is moved or
/// deleted while the Mac is asleep, or else nothing would switch the radios on
/// again.
enum HelperTool: String, CaseIterable {
    case blueutil
    case sleepwatcher

    private var original: URL {
        Bundle.main.bundleURL.appendingPathComponent("Contents/Helpers/\(rawValue)")
    }
    var copy: URL { AppFiles.folder.appendingPathComponent(copyName) }

    /// sleepwatcher is the one that macOS asks the user about, by the name of
    /// its file. "sleepwatcher" wouldn't tell them what this belongs to. If the
    /// name changes, macOS asks everybody once more.
    private var copyName: String { self == .sleepwatcher ? "BlueFizz Helper" : rawValue }

    var isCopied: Bool {
        guard let program = try? Data(contentsOf: original) else { return false }
        return (try? Data(contentsOf: copy)) == program
    }

    /// Leaves a copy alone that is the same already. macOS ties the permission
    /// to use Bluetooth to the path and the exact content of a program, so the
    /// user is only asked again after an update that comes with a new version.
    func putCopyInPlace() throws {
        if !isCopied {
            // Not FileManager.copyItem, because that also copies the mark that
            // the app was downloaded, and macOS blocks marked programs.
            try Data(contentsOf: original).write(to: copy, options: .atomic)
        }
        try FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: copy.path)
    }

    // MARK: - Homebrew

    /// Up to v0.2.2 the app came without the two, and setup had Homebrew
    /// install them. See SleepWakeService.usesHomebrew.
    var homebrewPath: String {
        switch self {
        case .blueutil: return "/opt/homebrew/bin/blueutil"
        // Homebrew keeps this path pointing at whichever version is installed.
        case .sleepwatcher: return "/opt/homebrew/opt/sleepwatcher/sbin/sleepwatcher"
        }
    }

    var isInHomebrew: Bool { FileManager.default.isExecutableFile(atPath: homebrewPath) }
}

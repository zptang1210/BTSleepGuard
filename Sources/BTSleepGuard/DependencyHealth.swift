import Foundation

/// Checks whether the pieces this app relies on (installed by
/// DependencyInstaller) are actually present and running. Used both to
/// decide whether to show the first-run "Setup Required" screen, and to
/// drive the "Fix Dependencies" banner if something breaks later (e.g. a
/// future macOS update changes something blueutil depends on, or the user
/// manually removed a package outside the app).
enum DependencyHealth {
    struct Result {
        var homebrewPresent: Bool
        var blueutilPresent: Bool
        var sleepwatcherPresent: Bool
        var sleepwatcherRunning: Bool
        var sleepScriptInstalled: Bool
        var wakeScriptInstalled: Bool

        var allHealthy: Bool {
            homebrewPresent && blueutilPresent && sleepwatcherPresent
                && sleepwatcherRunning && sleepScriptInstalled && wakeScriptInstalled
        }
    }

    static func check() -> Result {
        let home = FileManager.default.homeDirectoryForCurrentUser
        let sleepScript = home.appendingPathComponent(".sleep")
        let wakeScript = home.appendingPathComponent(".wakeup")

        return Result(
            homebrewPresent: FileManager.default.isExecutableFile(atPath: "/opt/homebrew/bin/brew"),
            blueutilPresent: BlueutilBridge.isInstalled,
            // Homebrew symlinks sleepwatcher's binary into sbin/, not bin/
            // (verified directly on this machine after `brew install`).
            sleepwatcherPresent: FileManager.default.isExecutableFile(atPath: "/opt/homebrew/sbin/sleepwatcher"),
            sleepwatcherRunning: isSleepwatcherLoaded(),
            sleepScriptInstalled: FileManager.default.isExecutableFile(atPath: sleepScript.path),
            wakeScriptInstalled: FileManager.default.isExecutableFile(atPath: wakeScript.path)
        )
    }

    private static func isSleepwatcherLoaded() -> Bool {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/bin/launchctl")
        process.arguments = ["list", "homebrew.mxcl.sleepwatcher"]
        process.standardOutput = Pipe()
        process.standardError = Pipe()
        do {
            try process.run()
            process.waitUntilExit()
            return process.terminationStatus == 0
        } catch {
            return false
        }
    }
}

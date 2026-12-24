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
        /// The app's own service with the app's own scripts. A sleepwatcher
        /// setup of the user's doesn't count, it knows nothing about our settings.
        var serviceRunning: Bool
        var scriptsInstalled: Bool

        var allHealthy: Bool {
            homebrewPresent && blueutilPresent && sleepwatcherPresent
                && serviceRunning && scriptsInstalled
        }
    }

    static func check() -> Result {
        Result(
            homebrewPresent: FileManager.default.isExecutableFile(atPath: "/opt/homebrew/bin/brew"),
            blueutilPresent: HomebrewPackage.blueutil.isInstalled,
            sleepwatcherPresent: HomebrewPackage.sleepwatcher.isInstalled,
            serviceRunning: SleepWakeService.isRunning,
            scriptsInstalled: SleepWakeService.scriptsInstalled
        )
    }
}

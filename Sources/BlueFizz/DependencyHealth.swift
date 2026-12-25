import Foundation

/// Checks whether the pieces this app relies on (installed by
/// DependencyInstaller) are actually present and running. Used both to
/// decide whether to show the first-run "Setup Required" screen, and to
/// drive the "Fix Dependencies" banner if something breaks later (e.g. the
/// user removed the service, or a tool that the app still uses from Homebrew).
enum DependencyHealth {
    struct Result {
        /// blueutil and sleepwatcher.
        var toolsPresent: Bool
        /// The app's own service with the app's own scripts. A sleepwatcher
        /// setup of the user's doesn't count, it knows nothing about our settings.
        var serviceRunning: Bool
        var scriptsInstalled: Bool

        var allHealthy: Bool { toolsPresent && serviceRunning && scriptsInstalled }
    }

    static func check() -> Result {
        Result(
            toolsPresent: SleepWakeService.toolsInstalled,
            serviceRunning: SleepWakeService.isRunning,
            scriptsInstalled: SleepWakeService.scriptsInstalled
        )
    }
}

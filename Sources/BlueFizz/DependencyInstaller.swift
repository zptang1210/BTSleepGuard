import Foundation

/// One-click install and one-click uninstall. Both are just a sequence of
/// steps with progress callbacks; the scripts and the background service
/// they set up are SleepWakeService's.
///
/// Deliberately NOT @MainActor: having Homebrew uninstall something can take
/// several seconds, and running it here (off the main actor, with the
/// actual Process work explicitly dispatched to a background queue in
/// `runBrew`) keeps the UI responsive. Any touch of AppState hops to
/// MainActor explicitly via `MainActor.run`.
enum DependencyInstaller {
    struct StepError: Error {
        let stepDescription: String
        let detail: String
    }

    // MARK: - Which Homebrew packages are ours to remove

    /// What setup had Homebrew install, back when it did that (up to v0.2.2).
    /// Packages it found already there aren't in this list. v0.1.0 didn't
    /// record any, so where it did the setup both count as the user's.
    private static var installedBySetup: [HelperTool] {
        (UserDefaults.standard.stringArray(forKey: "packagesInstalledByApp") ?? []).compactMap(HelperTool.init)
    }

    /// The Homebrew packages this app has something to do with. Any others the
    /// user may have are none of its business, even if they are the same two.
    static var homebrewPackages: [HelperTool] {
        SleepWakeService.usesHomebrew ? HelperTool.allCases : installedBySetup.filter(\.isInHomebrew)
    }

    /// What uninstall() would remove from Homebrew right now.
    static var packagesToUninstall: [HelperTool] {
        installedBySetup.filter { package in
            package.isInHomebrew
                && !(package == .sleepwatcher && SleepWakeService.isHomebrewServiceRunning)
        }
    }

    // MARK: - Install

    static func install(progress: @escaping (String) -> Void) async -> Result<Void, StepError> {
        let strings = await MainActor.run { AppState.shared.strings }

        progress(strings.stepInstallService)
        if let error = SleepWakeService.writeFiles() {
            return .failure(StepError(stepDescription: strings.stepInstallService, detail: error))
        }

        progress(strings.stepStartService)
        if let error = SleepWakeService.start() {
            return .failure(StepError(
                stepDescription: strings.stepStartService,
                detail: SleepWakeService.isSwitchedOffInSettings ? strings.serviceSwitchedOff : error
            ))
        }
        await LegacySetup.removeLeftovers()

        progress(strings.stepVerify)
        let health = DependencyHealth.check()
        guard health.allHealthy else {
            return .failure(StepError(
                stepDescription: strings.stepVerify,
                detail: "tools=\(health.toolsPresent) running=\(health.serviceRunning) scripts=\(health.scriptsInstalled)"
            ))
        }

        return .success(())
    }

    // MARK: - Uninstall

    /// Removes what the app added and nothing else. In particular, ~/.sleep,
    /// ~/.wakeup, Homebrew's sleepwatcher service and any package that setup
    /// didn't install itself all stay.
    static func uninstall(progress: @escaping (String) -> Void) async {
        let strings = await MainActor.run { AppState.shared.strings }
        let fm = FileManager.default

        progress(strings.uninstallStepDisableToggle)
        await MainActor.run {
            AppState.shared.autoToggleEnabled = false
            AppState.shared.wifiAutoToggleEnabled = false
        }
        await SleepWakeService.restoreRadios()

        progress(strings.uninstallStepUnregisterLogin)
        try? await MainActor.run { try LaunchAtLogin.setEnabled(false) }

        progress(strings.uninstallStepStopService)
        SleepWakeService.remove()
        await LegacySetup.removeLeftovers()

        let packages = packagesToUninstall.map(\.rawValue)
        if !packages.isEmpty {
            progress(strings.uninstallStepBrewUninstall)
            _ = await runBrew(["uninstall"] + packages)
        }

        progress(strings.uninstallStepRemoveFiles)
        try? fm.removeItem(at: AppFiles.folder)

        progress(strings.uninstallStepClearDefaults)
        UserDefaults.standard.removePersistentDomain(forName: AppIdentifiers.bundleID)

        if !packages.isEmpty {
            progress(strings.uninstallStepCleanupCache)
            _ = await runBrew(["cleanup", "-s"] + packages)
        }

        progress(strings.uninstallStepRemoveApp)
        // Deleting our own running bundle is safe on macOS — the process
        // keeps running from the already-open inode until it quits.
        for name in ["BlueFizz", FormerApp.name] {
            try? fm.removeItem(atPath: "/Applications/\(name).app")
        }
        if let app = InstalledApp.url {
            try? fm.removeItem(at: app)
        }

        await MainActor.run { AppState.shared.isUninstalled = true }
    }

    // MARK: - Shared helpers

    /// Returns nil on success, otherwise what brew printed as the error.
    ///
    /// Left to itself, brew uses the occasion to remove every package that was
    /// only installed for another one and isn't needed by any now. The user may
    /// be using such a package all the same.
    static func runBrew(_ arguments: [String]) async -> String? {
        await withCheckedContinuation { continuation in
            DispatchQueue.global(qos: .utility).async {
                continuation.resume(returning: CommandLineTool.run(
                    "/opt/homebrew/bin/brew", arguments, environment: ["HOMEBREW_NO_AUTOREMOVE": "1"]
                ))
            }
        }
    }
}

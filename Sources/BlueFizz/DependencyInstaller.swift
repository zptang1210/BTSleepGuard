import Foundation

/// The two Homebrew packages the sleep/wake scripts need.
enum HomebrewPackage: String, CaseIterable {
    case blueutil
    case sleepwatcher

    private var path: String {
        switch self {
        case .blueutil: return SleepWakeService.blueutilPath
        case .sleepwatcher: return SleepWakeService.sleepwatcherPath
        }
    }

    var isInstalled: Bool { FileManager.default.isExecutableFile(atPath: path) }
}

/// One-click install and one-click uninstall. Both are just a sequence of
/// steps with progress callbacks; the scripts and the background service
/// they set up are SleepWakeService's.
///
/// Deliberately NOT @MainActor: the brew install/uninstall calls can take
/// several seconds, and running them here (off the main actor, with the
/// actual Process work explicitly dispatched to a background queue in
/// `runBrew`) keeps the UI responsive. Any touch of AppState hops to
/// MainActor explicitly via `MainActor.run`.
enum DependencyInstaller {
    struct StepError: Error {
        let stepDescription: String
        let detail: String
    }

    // MARK: - Which Homebrew packages are ours to remove

    private static let installedBySetupKey = "packagesInstalledByApp"

    /// The packages setup had to install, as opposed to the ones it found
    /// already there. v0.1.0 didn't record this, so where it did the setup
    /// this is empty and both packages count as the user's.
    private static var installedBySetup: [HomebrewPackage] {
        get { (UserDefaults.standard.stringArray(forKey: installedBySetupKey) ?? []).compactMap(HomebrewPackage.init) }
        set { UserDefaults.standard.set(newValue.map(\.rawValue), forKey: installedBySetupKey) }
    }

    /// What uninstall() would remove from Homebrew right now.
    static var packagesToUninstall: [HomebrewPackage] {
        installedBySetup.filter { package in
            package.isInstalled
                && !(package == .sleepwatcher && SleepWakeService.isHomebrewServiceRunning)
        }
    }

    // MARK: - Install

    static func install(progress: @escaping (String) -> Void) async -> Result<Void, StepError> {
        let strings = await MainActor.run { AppState.shared.strings }

        progress(strings.stepCheckHomebrew)
        guard FileManager.default.isExecutableFile(atPath: "/opt/homebrew/bin/brew") else {
            return .failure(StepError(stepDescription: strings.stepCheckHomebrew, detail: strings.homebrewMissing))
        }

        let missing = HomebrewPackage.allCases.filter { !$0.isInstalled }
        if !missing.isEmpty {
            progress("\(strings.stepInstallPackages) \(strings.mayTakeMinutes)")
            let error = await runBrew(["install"] + missing.map(\.rawValue))
            // Recorded before looking at the error, because brew may have
            // installed one of them and failed on the other.
            let before = installedBySetup
            installedBySetup = HomebrewPackage.allCases.filter {
                before.contains($0) || (missing.contains($0) && $0.isInstalled)
            }
            if let error {
                let command = "brew install " + missing.map(\.rawValue).joined(separator: " ")
                return .failure(StepError(
                    stepDescription: strings.stepInstallPackages,
                    detail: "\(summary(ofBrewError: error))\n\(String(format: strings.brewErrorHint, command))"
                ))
            }
        }

        progress(strings.stepWriteScripts)
        if let error = SleepWakeService.writeFiles() {
            return .failure(StepError(stepDescription: strings.stepWriteScripts, detail: error))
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
                detail: "blueutil=\(health.blueutilPresent) sleepwatcher=\(health.sleepwatcherPresent) running=\(health.serviceRunning) scripts=\(health.scriptsInstalled)"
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

    /// The part that says what went wrong, and no more of it than fits into the
    /// popover: warnings can come first, and a whole build log can follow.
    private static func summary(ofBrewError text: String) -> String {
        let start = text.range(of: "Error: ")?.lowerBound ?? text.startIndex
        let summary = text[start...].trimmingCharacters(in: .whitespacesAndNewlines)
        return summary.count > 300 ? summary.prefix(300) + "…" : summary
    }
}

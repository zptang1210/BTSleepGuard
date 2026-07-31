import Foundation

/// One-click install and one-click uninstall. Both are just a sequence of
/// shell-outs with progress callbacks; the actual sleep/wake automation
/// scripts are embedded here as string constants so the app never depends
/// on its own source/build directory still existing on disk.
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

    // MARK: - Embedded scripts

    static let sleepScriptContent = """
    #!/bin/bash
    BLUEUTIL=/opt/homebrew/bin/blueutil
    BUNDLE_ID=\(AppIdentifiers.bundleID)
    STATE_FILE="$HOME/.bluetooth_prev_state"
    HISTORY_LOG="$HOME/Library/Application Support/BTSleepGuard/history.log"

    ENABLED=$(defaults read "$BUNDLE_ID" enabled 2>/dev/null || echo 0)
    SUSPENDED=$(defaults read "$BUNDLE_ID" automationSuspended 2>/dev/null || echo 0)
    [ "$ENABLED" != "1" ] && exit 0
    [ "$SUSPENDED" == "1" ] && exit 0

    mkdir -p "$(dirname "$HISTORY_LOG")"
    "$BLUEUTIL" -p > "$STATE_FILE"
    "$BLUEUTIL" -p 0
    echo "$(date -u +%FT%TZ) sleepOff success prev=$(cat "$STATE_FILE")" >> "$HISTORY_LOG"

    RETENTION_DAYS=$(defaults read "$BUNDLE_ID" logRetentionDays 2>/dev/null || echo 30)
    if [ "$RETENTION_DAYS" != "0" ]; then
      CUTOFF=$(date -u -v-"${RETENTION_DAYS}"d +%FT%TZ 2>/dev/null)
      if [ -n "$CUTOFF" ]; then
        awk -v c="$CUTOFF" '$1 >= c' "$HISTORY_LOG" > "$HISTORY_LOG.tmp" && mv "$HISTORY_LOG.tmp" "$HISTORY_LOG"
      fi
    fi
    tail -n 2000 "$HISTORY_LOG" > "$HISTORY_LOG.tmp" && mv "$HISTORY_LOG.tmp" "$HISTORY_LOG"
    """

    static let wakeScriptContent = """
    #!/bin/bash
    BLUEUTIL=/opt/homebrew/bin/blueutil
    BUNDLE_ID=\(AppIdentifiers.bundleID)
    STATE_FILE="$HOME/.bluetooth_prev_state"
    HISTORY_LOG="$HOME/Library/Application Support/BTSleepGuard/history.log"

    ENABLED=$(defaults read "$BUNDLE_ID" enabled 2>/dev/null || echo 0)
    SUSPENDED=$(defaults read "$BUNDLE_ID" automationSuspended 2>/dev/null || echo 0)
    [ "$ENABLED" != "1" ] && exit 0
    [ "$SUSPENDED" == "1" ] && exit 0

    mkdir -p "$(dirname "$HISTORY_LOG")"
    if [ -f "$STATE_FILE" ]; then
      PREV=$(cat "$STATE_FILE")
      "$BLUEUTIL" -p "$PREV"
      echo "$(date -u +%FT%TZ) wakeRestore success prev=$PREV" >> "$HISTORY_LOG"
    else
      echo "$(date -u +%FT%TZ) wakeRestore skipped noPrevState" >> "$HISTORY_LOG"
    fi

    RETENTION_DAYS=$(defaults read "$BUNDLE_ID" logRetentionDays 2>/dev/null || echo 30)
    if [ "$RETENTION_DAYS" != "0" ]; then
      CUTOFF=$(date -u -v-"${RETENTION_DAYS}"d +%FT%TZ 2>/dev/null)
      if [ -n "$CUTOFF" ]; then
        awk -v c="$CUTOFF" '$1 >= c' "$HISTORY_LOG" > "$HISTORY_LOG.tmp" && mv "$HISTORY_LOG.tmp" "$HISTORY_LOG"
      fi
    fi
    tail -n 2000 "$HISTORY_LOG" > "$HISTORY_LOG.tmp" && mv "$HISTORY_LOG.tmp" "$HISTORY_LOG"
    """

    // MARK: - Install

    static func install(progress: @escaping (String) -> Void) async -> Result<Void, StepError> {
        let strings = await MainActor.run { AppState.shared.strings }

        progress(strings.stepCheckHomebrew)
        guard FileManager.default.isExecutableFile(atPath: "/opt/homebrew/bin/brew") else {
            return .failure(StepError(stepDescription: strings.stepCheckHomebrew, detail: strings.homebrewMissing))
        }

        progress(strings.stepInstallPackages)
        if let error = await runBrew(["install", "blueutil", "sleepwatcher"]) {
            return .failure(StepError(stepDescription: strings.stepInstallPackages, detail: error))
        }

        progress(strings.stepWriteScripts)
        if let error = writeScripts() {
            return .failure(StepError(stepDescription: strings.stepWriteScripts, detail: error))
        }

        progress(strings.stepStartService)
        if let error = await runBrew(["services", "start", "sleepwatcher"]) {
            return .failure(StepError(stepDescription: strings.stepStartService, detail: error))
        }

        progress(strings.stepVerify)
        // brew services can take a moment to actually register the launchd job.
        try? await Task.sleep(nanoseconds: 1_500_000_000)
        let health = DependencyHealth.check()
        guard health.allHealthy else {
            return .failure(StepError(
                stepDescription: strings.stepVerify,
                detail: "blueutil=\(health.blueutilPresent) sleepwatcher=\(health.sleepwatcherPresent) running=\(health.sleepwatcherRunning) scripts=\(health.sleepScriptInstalled && health.wakeScriptInstalled)"
            ))
        }

        return .success(())
    }

    private static func writeScripts() -> String? {
        let home = FileManager.default.homeDirectoryForCurrentUser
        let sleepURL = home.appendingPathComponent(".sleep")
        let wakeURL = home.appendingPathComponent(".wakeup")
        do {
            try sleepScriptContent.write(to: sleepURL, atomically: true, encoding: .utf8)
            try wakeScriptContent.write(to: wakeURL, atomically: true, encoding: .utf8)
            try FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: sleepURL.path)
            try FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: wakeURL.path)
            return nil
        } catch {
            return error.localizedDescription
        }
    }

    // MARK: - Uninstall

    static func uninstall(progress: @escaping (String) -> Void) async -> Result<Void, StepError> {
        let strings = await MainActor.run { AppState.shared.strings }
        let home = FileManager.default.homeDirectoryForCurrentUser
        let fm = FileManager.default

        progress(strings.uninstallStepDisableToggle)
        await MainActor.run { AppState.shared.autoToggleEnabled = false }
        let stateFile = home.appendingPathComponent(".bluetooth_prev_state")
        if fm.fileExists(atPath: stateFile.path),
           let prevString = try? String(contentsOf: stateFile, encoding: .utf8) {
            let trimmed = prevString.trimmingCharacters(in: .whitespacesAndNewlines)
            if trimmed == "0" || trimmed == "1" {
                BlueutilBridge.setPowered(trimmed == "1")
            }
        }

        progress(strings.uninstallStepUnregisterLogin)
        try? await MainActor.run { try LaunchAtLogin.setEnabled(false) }

        progress(strings.uninstallStepStopService)
        _ = await runBrew(["services", "stop", "sleepwatcher"])

        progress(strings.uninstallStepBrewUninstall)
        _ = await runBrew(["uninstall", "sleepwatcher", "blueutil"])

        progress(strings.uninstallStepRemoveFiles)
        for path in [".sleep", ".wakeup", ".bluetooth_prev_state"] {
            try? fm.removeItem(at: home.appendingPathComponent(path))
        }

        progress(strings.uninstallStepClearDefaults)
        UserDefaults.standard.removePersistentDomain(forName: AppIdentifiers.bundleID)
        try? fm.removeItem(at: home.appendingPathComponent("Library/Application Support/BTSleepGuard"))

        progress(strings.uninstallStepCleanupCache)
        _ = await runBrew(["cleanup", "-s", "blueutil", "sleepwatcher"])

        progress(strings.uninstallStepRemoveApp)
        // Deleting our own running bundle is safe on macOS — the process
        // keeps running from the already-open inode until it quits.
        try? fm.removeItem(atPath: "/Applications/BTSleepGuard.app")

        return .success(())
    }

    // MARK: - Shared helpers

    private static func runBrew(_ arguments: [String]) async -> String? {
        await withCheckedContinuation { continuation in
            DispatchQueue.global(qos: .utility).async {
                let process = Process()
                process.executableURL = URL(fileURLWithPath: "/opt/homebrew/bin/brew")
                process.arguments = arguments
                let outPipe = Pipe()
                let errPipe = Pipe()
                process.standardOutput = outPipe
                process.standardError = errPipe
                do {
                    try process.run()
                    process.waitUntilExit()
                    if process.terminationStatus == 0 {
                        continuation.resume(returning: nil)
                    } else {
                        let errData = errPipe.fileHandleForReading.readDataToEndOfFile()
                        let errText = String(data: errData, encoding: .utf8) ?? "unknown error"
                        continuation.resume(returning: errText)
                    }
                } catch {
                    continuation.resume(returning: error.localizedDescription)
                }
            }
        }
    }
}

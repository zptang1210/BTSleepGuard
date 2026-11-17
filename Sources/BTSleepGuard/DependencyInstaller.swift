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
    //
    // Two independent settings drive these: `enabled` (Bluetooth) and
    // `wifiEnabled` (Wi-Fi). Bluetooth goes through blueutil; Wi-Fi goes
    // through the system's own `networksetup`, so it needs no extra
    // dependency.

    /// Shared by both scripts: paths, the settings the app persists to
    /// UserDefaults, and small helpers.
    private static let scriptPreamble = """
    #!/bin/bash
    BLUEUTIL=/opt/homebrew/bin/blueutil
    NETWORKSETUP=/usr/sbin/networksetup
    BUNDLE_ID=\(AppIdentifiers.bundleID)
    STATE_FILE="$HOME/.bluetooth_prev_state"
    WIFI_STATE_FILE="$HOME/.wifi_prev_state"
    HISTORY_LOG="$HOME/Library/Application Support/BTSleepGuard/history.log"

    BT_ENABLED=$(defaults read "$BUNDLE_ID" enabled 2>/dev/null || echo 0)
    WIFI_ENABLED=$(defaults read "$BUNDLE_ID" wifiEnabled 2>/dev/null || echo 0)
    SUSPENDED=$(defaults read "$BUNDLE_ID" automationSuspended 2>/dev/null || echo 0)

    log() { echo "$(date -u +%FT%TZ) $*" >> "$HISTORY_LOG"; }
    wifi_interface() {
      "$NETWORKSETUP" -listallhardwareports 2>/dev/null | awk '/^Hardware Port: (Wi-Fi|AirPort)$/{getline; print $2; exit}'
    }
    wifi_power() { "$NETWORKSETUP" -getairportpower "$1" 2>/dev/null | awk '{print $NF}'; }

    """

    /// Shared tail: applies the log retention setting, then a hard cap.
    private static let scriptLogCleanup = """

    RETENTION_DAYS=$(defaults read "$BUNDLE_ID" logRetentionDays 2>/dev/null || echo 30)
    if [ "$RETENTION_DAYS" != "0" ]; then
      CUTOFF=$(date -u -v-"${RETENTION_DAYS}"d +%FT%TZ 2>/dev/null)
      if [ -n "$CUTOFF" ]; then
        awk -v c="$CUTOFF" '$1 >= c' "$HISTORY_LOG" > "$HISTORY_LOG.tmp" && mv "$HISTORY_LOG.tmp" "$HISTORY_LOG"
      fi
    fi
    tail -n 2000 "$HISTORY_LOG" > "$HISTORY_LOG.tmp" && mv "$HISTORY_LOG.tmp" "$HISTORY_LOG"

    """

    static let sleepScriptContent = scriptPreamble + """

    [ "$SUSPENDED" == "1" ] && exit 0
    [ "$BT_ENABLED" != "1" ] && [ "$WIFI_ENABLED" != "1" ] && exit 0

    mkdir -p "$(dirname "$HISTORY_LOG")"

    if [ "$BT_ENABLED" == "1" ]; then
      "$BLUEUTIL" -p > "$STATE_FILE"
      "$BLUEUTIL" -p 0
      log "sleepOff success prev=$(cat "$STATE_FILE")"
    fi

    # WIFI_STATE_FILE is a marker, not a saved value: it exists only while
    # Wi-Fi is off because of this script, and ~/.wakeup removes it once
    # Wi-Fi is back on. If Wi-Fi is already off there is nothing to undo
    # later, so no marker is written -- and an existing one (a previous
    # sleep whose wake never ran) is left in place rather than lost.
    if [ "$WIFI_ENABLED" == "1" ]; then
      WIFI_IF=$(wifi_interface)
      if [ -z "$WIFI_IF" ]; then
        log "wifiSleepOff skipped noInterface"
      elif [ "$(wifi_power "$WIFI_IF")" != "On" ]; then
        log "wifiSleepOff skipped alreadyOff"
      else
        echo 1 > "$WIFI_STATE_FILE"
        "$NETWORKSETUP" -setairportpower "$WIFI_IF" off
        if [ "$(wifi_power "$WIFI_IF")" == "Off" ]; then
          log "wifiSleepOff success"
        else
          rm -f "$WIFI_STATE_FILE"
          log "wifiSleepOff failed"
        fi
      fi
    fi

    """ + scriptLogCleanup

    static let wakeScriptContent = scriptPreamble + """

    RESTORE_BT=0
    [ "$BT_ENABLED" == "1" ] && [ "$SUSPENDED" != "1" ] && RESTORE_BT=1
    # A pending Wi-Fi marker is honored no matter what the settings say by
    # now: it means ~/.sleep switched Wi-Fi off, and undoing that is always
    # right.
    [ "$RESTORE_BT" != "1" ] && [ ! -f "$WIFI_STATE_FILE" ] && exit 0

    mkdir -p "$(dirname "$HISTORY_LOG")"

    # Wi-Fi first -- rejoining a network is the slow part of waking up.
    # The marker is only removed once Wi-Fi is confirmed on, so a failed
    # attempt gets retried by the next wake or the next app launch.
    if [ -f "$WIFI_STATE_FILE" ]; then
      WIFI_IF=$(wifi_interface)
      for _ in 1 2 3; do
        "$NETWORKSETUP" -setairportpower "$WIFI_IF" on
        [ "$(wifi_power "$WIFI_IF")" == "On" ] && break
        sleep 1
      done
      if [ "$(wifi_power "$WIFI_IF")" == "On" ]; then
        rm -f "$WIFI_STATE_FILE"
        log "wifiWakeRestore success"
      else
        log "wifiWakeRestore failed"
      fi
    fi

    if [ "$RESTORE_BT" == "1" ]; then
      if [ -f "$STATE_FILE" ]; then
        PREV=$(cat "$STATE_FILE")
        "$BLUEUTIL" -p "$PREV"
        log "wakeRestore success prev=$PREV"
      else
        log "wakeRestore skipped noPrevState"
      fi
    fi

    """ + scriptLogCleanup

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

    /// Called on every app launch. Setup writes ~/.sleep and ~/.wakeup
    /// exactly once, so without this an updated app would keep running
    /// whatever script versions the original install left behind.
    ///
    /// Only ever replaces scripts that are recognizably ours (they embed
    /// our bundle ID): never creates them from nothing — that's install()'s
    /// job, behind the Setup screen — and never touches a ~/.sleep or
    /// ~/.wakeup someone wrote for their own sleepwatcher use.
    static func refreshScriptsIfOutdated() {
        let home = FileManager.default.homeDirectoryForCurrentUser
        let expected = [".sleep": sleepScriptContent, ".wakeup": wakeScriptContent]
        var outdated = false
        for (name, content) in expected {
            guard let installed = try? String(contentsOf: home.appendingPathComponent(name), encoding: .utf8),
                  installed.contains(AppIdentifiers.bundleID) else { return }
            if installed != content { outdated = true }
        }
        if outdated { _ = writeScripts() }
    }

    // MARK: - Uninstall

    static func uninstall(progress: @escaping (String) -> Void) async -> Result<Void, StepError> {
        let strings = await MainActor.run { AppState.shared.strings }
        let home = FileManager.default.homeDirectoryForCurrentUser
        let fm = FileManager.default

        progress(strings.uninstallStepDisableToggle)
        await MainActor.run {
            AppState.shared.autoToggleEnabled = false
            AppState.shared.wifiAutoToggleEnabled = false
        }
        WiFiBridge.restoreIfPending()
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
        for path in [".sleep", ".wakeup", ".bluetooth_prev_state", ".wifi_prev_state"] {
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

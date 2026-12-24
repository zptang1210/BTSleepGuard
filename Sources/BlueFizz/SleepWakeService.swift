import Foundation

/// Everything the app keeps on disk besides its settings, all of it in one
/// folder of its own. That one has kept the app's former name (see FormerApp),
/// so that history and state survive the update without having to be moved.
enum AppFiles {
    /// The same folder as `folder`, the way a shell spells it.
    static let folderInShell = "$HOME/Library/Application Support/BTSleepGuard"

    static var folder: URL {
        FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent("Library/Application Support/BTSleepGuard")
    }
    static var sleepScript: URL { folder.appendingPathComponent("sleep.sh") }
    static var wakeScript: URL { folder.appendingPathComponent("wakeup.sh") }
    static var historyLog: URL { folder.appendingPathComponent("history.log") }

    /// These two exist only while sleep.sh has that radio switched off: it
    /// creates them, wakeup.sh removes them once the radio is back on.
    static var bluetoothMarker: URL { folder.appendingPathComponent("bluetooth_off_by_us") }
    static var wifiMarker: URL { folder.appendingPathComponent("wifi_off_by_us") }
}

/// The background half of the app: sleep.sh and wakeup.sh, plus a LaunchAgent
/// that keeps a sleepwatcher running which calls them. launchd supervises it
/// independently of the UI, so the app crashing doesn't end the protection.
///
/// Homebrew comes with a sleepwatcher service too, but that one runs ~/.sleep
/// and ~/.wakeup, which is where its users are told to put their own scripts.
/// v0.1.0 used those two files regardless and overwrote, and on uninstall
/// deleted, whatever was in them. Hence a second sleepwatcher that is pointed
/// at the app's own files: the user's scripts, and the service that runs
/// them, are left alone (see LegacySetup for the one exception).
enum SleepWakeService {
    static let label = "\(AppIdentifiers.bundleID).sleepwatcher"
    /// Homebrew keeps this path pointing at whichever version is installed.
    static let sleepwatcherPath = "/opt/homebrew/opt/sleepwatcher/sbin/sleepwatcher"

    private static let domain = "gui/\(getuid())"
    private static var agentURL: URL {
        FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent("Library/LaunchAgents/\(label).plist")
    }

    private static var agentDefinition: [String: Any] {
        [
            "Label": label,
            // sleepwatcher passes these commands to a shell. Without the
            // inner quotes the shell splits the path at the space in
            // "Application Support", and then nothing runs at all.
            "ProgramArguments": [
                sleepwatcherPath,
                "-s", "\"\(AppFiles.folderInShell)/sleep.sh\"",
                "-w", "\"\(AppFiles.folderInShell)/wakeup.sh\"",
            ],
            "RunAtLoad": true,
            "KeepAlive": true,
        ]
    }

    // MARK: - Status

    static var isInstalled: Bool { FileManager.default.fileExists(atPath: agentURL.path) }
    static var isRunning: Bool { isLoaded(label) }

    static var scriptsInstalled: Bool {
        FileManager.default.isExecutableFile(atPath: AppFiles.sleepScript.path)
            && FileManager.default.isExecutableFile(atPath: AppFiles.wakeScript.path)
    }

    /// Homebrew's own service, i.e. the one that belongs to the user.
    static var isHomebrewServiceRunning: Bool { isLoaded("homebrew.mxcl.sleepwatcher") }

    private static func isLoaded(_ label: String) -> Bool { launchctl("list", label) == nil }

    // MARK: - Changes
    //
    // These return nil on success and an error message otherwise.

    /// Nobody but the app has anything in these files, so there is nothing
    /// to check for before overwriting them.
    static func writeFiles() -> String? {
        let fm = FileManager.default
        do {
            try fm.createDirectory(at: AppFiles.folder, withIntermediateDirectories: true)
            for (url, content) in [(AppFiles.sleepScript, sleepScript), (AppFiles.wakeScript, wakeScript)] {
                try content.write(to: url, atomically: true, encoding: .utf8)
                try fm.setAttributes([.posixPermissions: 0o755], ofItemAtPath: url.path)
            }
            try fm.createDirectory(at: agentURL.deletingLastPathComponent(), withIntermediateDirectories: true)
            try PropertyListSerialization.data(fromPropertyList: agentDefinition, format: .xml, options: 0)
                .write(to: agentURL, options: .atomic)
            return nil
        } catch {
            return error.localizedDescription
        }
    }

    static func start() -> String? {
        stop()
        return launchctl("bootstrap", domain, agentURL.path)
    }

    private static func stop() {
        launchctl("bootout", "\(domain)/\(label)")
        // Normally gone by the time bootout returns. That isn't guaranteed
        // though, and launchd refuses to start a job it is still stopping.
        var checks = 0
        while isRunning, checks < 30 {
            usleep(100_000)
            checks += 1
        }
    }

    /// Called on every app launch once set up. Setup runs only once, so
    /// without this an updated app would keep running the scripts that the
    /// originally installed version wrote.
    static func update() {
        let agentChanged = NSDictionary(contentsOf: agentURL)?.isEqual(to: agentDefinition) != true
        if writeFiles() == nil, agentChanged {
            _ = start()
        }
    }

    static func remove() {
        stop()
        try? FileManager.default.removeItem(at: agentURL)
    }

    @discardableResult
    private static func launchctl(_ arguments: String...) -> String? {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/bin/launchctl")
        process.arguments = arguments
        let errorPipe = Pipe()
        process.standardOutput = FileHandle.nullDevice
        process.standardError = errorPipe
        do {
            try process.run()
        } catch {
            return error.localizedDescription
        }
        let errorText = String(decoding: errorPipe.fileHandleForReading.readDataToEndOfFile(), as: UTF8.self)
        process.waitUntilExit()
        return process.terminationStatus == 0 ? nil : errorText
    }

    // MARK: - Scripts
    //
    // Embedded as string constants so the app never depends on its own
    // source/build directory still existing on disk.
    //
    // Two independent settings drive these: `bluetoothEnabled` and
    // `wifiEnabled`. Bluetooth goes through blueutil; Wi-Fi goes through the
    // system's own `networksetup`, so it needs no extra dependency.
    //
    // Both radios are undone the same way: only if sleep.sh is what switched
    // them off, which the marker files keep track of. Saving the state before
    // sleep and putting it back afterwards, as v0.1.0 did for Bluetooth, goes
    // wrong as soon as anything else reacts to the same sleep: if a script of
    // the user's has already switched Bluetooth off, "off" is what gets saved
    // and restored, and Bluetooth stays off after waking.

    /// Shared by both scripts: paths, the settings the app persists to
    /// UserDefaults, and small helpers.
    private static let scriptPreamble = """
    #!/bin/bash
    # Written by BlueFizz and rewritten every time the app starts, so don't edit
    # it. To run commands of your own on sleep and wake, put them in ~/.sleep
    # and ~/.wakeup and run: brew services start sleepwatcher
    # The app leaves those two files alone.
    BLUEUTIL=/opt/homebrew/bin/blueutil
    NETWORKSETUP=/usr/sbin/networksetup
    BUNDLE_ID=\(AppIdentifiers.bundleID)
    DATA_DIR="\(AppFiles.folderInShell)"
    BT_MARKER="$DATA_DIR/bluetooth_off_by_us"
    WIFI_MARKER="$DATA_DIR/wifi_off_by_us"
    HISTORY_LOG="$DATA_DIR/history.log"

    BT_ENABLED=$(defaults read "$BUNDLE_ID" bluetoothEnabled 2>/dev/null || echo 0)
    WIFI_ENABLED=$(defaults read "$BUNDLE_ID" wifiEnabled 2>/dev/null || echo 0)
    SUSPENDED=$(defaults read "$BUNDLE_ID" automationSuspended 2>/dev/null || echo 0)

    log() { echo "$(date -u +%FT%TZ) $*" >> "$HISTORY_LOG"; }
    bt_power() { "$BLUEUTIL" -p 2>/dev/null; }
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

    private static let sleepScript = scriptPreamble + """

    [ "$SUSPENDED" == "1" ] && exit 0
    [ "$BT_ENABLED" != "1" ] && [ "$WIFI_ENABLED" != "1" ] && exit 0

    # The marker files exist only while a radio is off because of this script,
    # and wakeup.sh removes them once it is back on. If a radio is already off
    # there is nothing to undo later, so no marker is written -- and an
    # existing one (a previous sleep whose wake never ran) is left in place
    # rather than lost.
    if [ "$BT_ENABLED" == "1" ]; then
      case "$(bt_power)" in
        1)
          echo 1 > "$BT_MARKER"
          "$BLUEUTIL" -p 0
          if [ "$(bt_power)" == "0" ]; then
            log "sleepOff success"
          else
            rm -f "$BT_MARKER"
            log "sleepOff failed"
          fi
          ;;
        0) log "sleepOff skipped alreadyOff" ;;
        *) log "sleepOff failed noState" ;;
      esac
    fi

    if [ "$WIFI_ENABLED" == "1" ]; then
      WIFI_IF=$(wifi_interface)
      if [ -z "$WIFI_IF" ]; then
        log "wifiSleepOff skipped noInterface"
      elif [ "$(wifi_power "$WIFI_IF")" != "On" ]; then
        log "wifiSleepOff skipped alreadyOff"
      else
        echo 1 > "$WIFI_MARKER"
        "$NETWORKSETUP" -setairportpower "$WIFI_IF" off
        if [ "$(wifi_power "$WIFI_IF")" == "Off" ]; then
          log "wifiSleepOff success"
        else
          rm -f "$WIFI_MARKER"
          log "wifiSleepOff failed"
        fi
      fi
    fi

    """ + scriptLogCleanup

    private static let wakeScript = scriptPreamble + """

    # A marker is honored no matter what the settings say by now: it means
    # sleep.sh switched that radio off, and undoing that is always right.
    [ ! -f "$BT_MARKER" ] && [ ! -f "$WIFI_MARKER" ] && exit 0

    # Wi-Fi first -- rejoining a network is the slow part of waking up.
    # A marker is only removed once its radio is confirmed on, so a failed
    # attempt gets retried by the next wake.
    if [ -f "$WIFI_MARKER" ]; then
      WIFI_IF=$(wifi_interface)
      for _ in 1 2 3; do
        "$NETWORKSETUP" -setairportpower "$WIFI_IF" on
        [ "$(wifi_power "$WIFI_IF")" == "On" ] && break
        sleep 1
      done
      if [ "$(wifi_power "$WIFI_IF")" == "On" ]; then
        rm -f "$WIFI_MARKER"
        log "wifiWakeRestore success"
      else
        log "wifiWakeRestore failed"
      fi
    fi

    if [ -f "$BT_MARKER" ]; then
      "$BLUEUTIL" -p 1
      if [ "$(bt_power)" == "1" ]; then
        rm -f "$BT_MARKER"
        log "wakeRestore success"
      else
        log "wakeRestore failed"
      fi
    fi

    """ + scriptLogCleanup
}

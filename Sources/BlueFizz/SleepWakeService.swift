import Foundation
import ServiceManagement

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
    static var accessScript: URL { folder.appendingPathComponent("access.sh") }
    static var historyLog: URL { folder.appendingPathComponent("history.log") }

    /// These two exist only while sleep.sh has that radio switched off: it
    /// creates them, wakeup.sh removes them once the radio is back on.
    static var bluetoothMarker: URL { folder.appendingPathComponent("bluetooth_off_by_us") }
    static var wifiMarker: URL { folder.appendingPathComponent("wifi_off_by_us") }

    /// What access.sh found out.
    static var accessResult: URL { folder.appendingPathComponent("bluetooth_access") }
}

/// Whether macOS lets the background service use Bluetooth.
enum BluetoothAccess {
    /// The user hasn't answered yet, or hasn't been asked.
    case undecided
    case refused
    case allowed
}

/// The background half of the app: sleep.sh and wakeup.sh, plus a LaunchAgent
/// that keeps a sleepwatcher running which calls them. launchd runs it whether
/// or not the app is open, so sleep.sh looks for the app and does nothing
/// without it. wakeup.sh works either way: a radio that sleep.sh switched off
/// has to come back on, even if the app has quit or the Mac has restarted in
/// the meantime.
///
/// Homebrew comes with a sleepwatcher service too, but that one runs ~/.sleep
/// and ~/.wakeup, which is where its users are told to put their own scripts.
/// v0.1.0 used those two files regardless and overwrote, and on uninstall
/// deleted, whatever was in them. Hence a second sleepwatcher that is pointed
/// at the app's own files: the user's scripts, and the service that runs
/// them, are left alone (see LegacySetup for the one exception).
enum SleepWakeService {
    static let label = "\(AppIdentifiers.bundleID).sleepwatcher"
    private static let loginLabel = "\(label).login"

    private static let domain = "gui/\(getuid())"
    private static var agentURL: URL { agentURL(label) }
    private static func agentURL(_ label: String) -> URL {
        FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent("Library/LaunchAgents/\(label).plist")
    }

    /// Whether the service runs Homebrew's blueutil and sleepwatcher instead of
    /// the app's own. That is how setup did it up to v0.2.2, and a Mac that was
    /// set up then stays with it for as long as both are there. Changing over
    /// would only make macOS ask about Bluetooth once more.
    static var usesHomebrew: Bool {
        guard HelperTool.allCases.allSatisfy(\.isInHomebrew) else { return false }
        guard let agent = NSDictionary(contentsOf: agentURL) else {
            // v0.1.0 had no agent of its own, it used Homebrew's service.
            return LegacySetup.isPresent
        }
        return (agent["ProgramArguments"] as? [String])?.first == HelperTool.sleepwatcher.homebrewPath
    }

    private static var sleepwatcherPath: String {
        usesHomebrew ? HelperTool.sleepwatcher.homebrewPath : HelperTool.sleepwatcher.copy.path
    }
    private static var blueutilPathInShell: String {
        let copy = HelperTool.blueutil.copy.lastPathComponent
        return usesHomebrew ? HelperTool.blueutil.homebrewPath : "\(AppFiles.folderInShell)/\(copy)"
    }

    /// What macOS calls the service when it asks about permissions, and in
    /// System Settings.
    static var nameInSystemSettings: String { URL(fileURLWithPath: sleepwatcherPath).lastPathComponent }

    private static var agentDefinition: [String: Any] {
        [
            "Label": label,
            "ProgramArguments": [
                sleepwatcherPath,
                "-s", command(AppFiles.sleepScript),
                "-w", command(AppFiles.wakeScript),
            ],
            "RunAtLoad": true,
            "KeepAlive": true,
        ]
    }

    /// sleepwatcher passes its commands to a shell. Without the quotes the
    /// shell splits the path at the space in "Application Support", and then
    /// nothing runs at all.
    private static func command(_ script: URL) -> String {
        "\"\(AppFiles.folderInShell)/\(script.lastPathComponent)\""
    }

    // MARK: - Status

    static var isInstalled: Bool { FileManager.default.fileExists(atPath: agentURL.path) }
    static var isRunning: Bool { isLoaded(label) }

    static var toolsInstalled: Bool {
        usesHomebrew || HelperTool.allCases.allSatisfy {
            FileManager.default.isExecutableFile(atPath: $0.copy.path)
        }
    }

    static var scriptsInstalled: Bool {
        FileManager.default.isExecutableFile(atPath: AppFiles.sleepScript.path)
            && FileManager.default.isExecutableFile(atPath: AppFiles.wakeScript.path)
    }

    /// The user can switch the service off in System Settings, under Login
    /// Items. Only the user can switch it on again then, launchd refuses to.
    static var isSwitchedOffInSettings: Bool {
        SMAppService.statusForLegacyPlist(at: agentURL) == .requiresApproval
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
            if !usesHomebrew {
                for tool in HelperTool.allCases { try tool.putCopyInPlace() }
            }
            for (url, content) in [
                (AppFiles.sleepScript, sleepScript),
                (AppFiles.wakeScript, wakeScript),
                (AppFiles.accessScript, accessScript),
            ] {
                try content.write(to: url, atomically: true, encoding: .utf8)
                try fm.setAttributes([.posixPermissions: 0o755], ofItemAtPath: url.path)
            }
            try fm.createDirectory(at: agentURL.deletingLastPathComponent(), withIntermediateDirectories: true)
            for (url, definition) in [
                (agentURL, agentDefinition),
                // macOS restarts a sleeping Mac by itself to install an update,
                // and then there is no wake to switch the radios on again. This
                // does it after the next login, if there is anything to do. It
                // is never started from here.
                (agentURL(loginLabel), oneTimeJob(loginLabel, running: AppFiles.wakeScript)),
            ] {
                try PropertyListSerialization.data(fromPropertyList: definition, format: .xml, options: 0)
                    .write(to: url, options: .atomic)
            }
            return nil
        } catch {
            return error.localizedDescription
        }
    }

    static func start() -> String? {
        stop(label)
        return launchctl("bootstrap", domain, agentURL.path)
    }

    private static func stop(_ label: String) {
        launchctl("bootout", "\(domain)/\(label)")
        // Normally gone by the time bootout returns. That isn't guaranteed
        // though, and launchd refuses to start a job it is still stopping.
        var checks = 0
        while isLoaded(label), checks < 30 {
            usleep(100_000)
            checks += 1
        }
    }

    /// Called on every app launch once set up. Setup runs only once, so
    /// without this an updated app would keep running the scripts and tools that
    /// the originally installed version put there.
    static func update() {
        let agentChanged = NSDictionary(contentsOf: agentURL)?.isEqual(to: agentDefinition) != true
        let toolsChanged = !usesHomebrew && !HelperTool.allCases.allSatisfy(\.isCopied)
        if writeFiles() == nil, agentChanged || toolsChanged || !isRunning, !isSwitchedOffInSettings {
            _ = start()
        }
    }

    static func remove() {
        for label in [label, loginLabel, oneTimeLabel(AppFiles.wakeScript), oneTimeLabel(AppFiles.accessScript)] {
            stop(label)
            try? FileManager.default.removeItem(at: agentURL(label))
        }
    }

    @discardableResult
    private static func launchctl(_ arguments: String...) -> String? {
        CommandLineTool.run("/bin/launchctl", arguments)
    }

    // MARK: - Running a script right away

    /// For when the Mac never got to run wakeup.sh after sleep.sh. The one that
    /// runs after logging in covers most of that, but not if the service was
    /// removed or switched off meanwhile, for example. Returns once the radios
    /// are back on, or after 15 seconds.
    static func restoreRadios() async {
        guard hasRadioSwitchedOff else { return }
        runOnce(AppFiles.wakeScript)
        for _ in 0..<60 where hasRadioSwitchedOff {
            try? await Task.sleep(nanoseconds: 250_000_000)
        }
    }

    private static var hasRadioSwitchedOff: Bool {
        [AppFiles.bluetoothMarker, AppFiles.wifiMarker].contains {
            FileManager.default.fileExists(atPath: $0.path)
        }
    }

    /// Finds out whether the service may use Bluetooth, and makes macOS ask the
    /// user if it hasn't done so yet. Doesn't wait for the result, which
    /// `bluetoothAccess` has about a second later, or as soon as the user has
    /// answered.
    static func checkBluetoothAccess() {
        try? FileManager.default.removeItem(at: AppFiles.accessResult)
        runOnce(AppFiles.accessScript)
    }

    static var bluetoothAccess: BluetoothAccess? {
        let result = try? String(contentsOf: AppFiles.accessResult, encoding: .utf8)
        switch result?.trimmingCharacters(in: .whitespacesAndNewlines) {
        case "0": return .undecided
        case "1", "2": return .refused
        case "3": return .allowed
        default: return nil
        }
    }

    /// Has launchd run a script now, the way the service would on sleep or wake.
    private static func runOnce(_ script: URL) {
        let label = oneTimeLabel(script)
        let file = AppFiles.folder.appendingPathComponent("\(label).plist")
        stop(label)
        do {
            try PropertyListSerialization
                .data(fromPropertyList: oneTimeJob(label, running: script), format: .xml, options: 0)
                .write(to: file)
        } catch {
            return
        }
        launchctl("bootstrap", domain, file.path)
    }

    private static func oneTimeLabel(_ script: URL) -> String {
        "\(label).\(script.deletingPathExtension().lastPathComponent)"
    }

    /// Runs a script as soon as launchd loads it, and is done then.
    ///
    /// The app can't simply run it itself. macOS doesn't give access to
    /// Bluetooth to blueutil but to what launchd had started, here sleepwatcher.
    /// Started by the app, blueutil would count as the app: macOS would ask the
    /// user another time, and the answer would say nothing about the service.
    ///
    /// sleepwatcher has no option to just run something, but it can run a
    /// command once nobody has touched the Mac for a while. Here that is for
    /// 0.1 seconds (-t counts tenths), and the command then ends sleepwatcher.
    private static func oneTimeJob(_ label: String, running script: URL) -> [String: Any] {
        [
            "Label": label,
            "ProgramArguments": [sleepwatcherPath, "-t", "1", "-i", "\(command(script)); kill $PPID"],
            "RunAtLoad": true,
        ]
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
    private static var scriptPreamble: String { """
    #!/bin/bash
    # Written by BlueFizz and rewritten every time the app starts, so don't edit
    # it. To run commands of your own on sleep and wake, put them in ~/.sleep
    # and ~/.wakeup and use the sleepwatcher service from Homebrew:
    # brew install sleepwatcher && brew services start sleepwatcher
    # The app leaves those two files alone.
    BLUEUTIL="\(blueutilPathInShell)"
    NETWORKSETUP=/usr/sbin/networksetup
    BUNDLE_ID=\(AppIdentifiers.bundleID)
    DATA_DIR="\(AppFiles.folderInShell)"
    BT_MARKER="$DATA_DIR/bluetooth_off_by_us"
    WIFI_MARKER="$DATA_DIR/wifi_off_by_us"
    HISTORY_LOG="$DATA_DIR/history.log"

    BT_ENABLED=$(defaults read "$BUNDLE_ID" bluetoothEnabled 2>/dev/null || echo 0)
    WIFI_ENABLED=$(defaults read "$BUNDLE_ID" wifiEnabled 2>/dev/null || echo 0)

    log() { echo "$(date -u +%FT%TZ) $*" >> "$HISTORY_LOG"; }
    # Without an argument it prints whether Bluetooth is on, 0 and 1 switch it.
    # The time limit is there because blueutil doesn't come back for as long as
    # macOS is asking the user whether Bluetooth may be used.
    bluetooth() {
      local state=""
      read -r -t 10 state < <("$BLUEUTIL" -p "$@" 2>/dev/null; echo)
      echo "$state"
    }
    wifi_interface() {
      "$NETWORKSETUP" -listallhardwareports 2>/dev/null | awk '/^Hardware Port: (Wi-Fi|AirPort)$/{getline; print $2; exit}'
    }
    wifi_power() { "$NETWORKSETUP" -getairportpower "$1" 2>/dev/null | awk '{print $NF}'; }

    """ }

    /// Shared tail: applies the log retention setting, then a hard cap.
    private static let scriptLogCleanup = """

    # Not one name for all, as two of these scripts may be at it at the same time.
    TRIMMED="$HISTORY_LOG.$$"
    RETENTION_DAYS=$(defaults read "$BUNDLE_ID" logRetentionDays 2>/dev/null || echo 30)
    if [ "$RETENTION_DAYS" != "0" ]; then
      CUTOFF=$(date -u -v-"${RETENTION_DAYS}"d +%FT%TZ 2>/dev/null)
      if [ -n "$CUTOFF" ]; then
        awk -v c="$CUTOFF" '$1 >= c' "$HISTORY_LOG" > "$TRIMMED" && mv "$TRIMMED" "$HISTORY_LOG"
      fi
    fi
    tail -n 2000 "$HISTORY_LOG" > "$TRIMMED" && mv "$TRIMMED" "$HISTORY_LOG"

    """

    private static var sleepScript: String { scriptPreamble + """

    [ "$BT_ENABLED" != "1" ] && [ "$WIFI_ENABLED" != "1" ] && exit 0

    # Only while the user has BlueFizz running. Without its icon in the menu bar
    # nobody could tell why a radio goes off, or make it stop.
    /usr/bin/pgrep -qx -U "$UID" BlueFizz || exit 0

    # The marker files exist only while a radio is off because of this script,
    # and wakeup.sh removes them once it is back on. If a radio is already off
    # there is nothing to undo later, so no marker is written -- and an
    # existing one (a previous sleep whose wake never ran) is left in place
    # rather than lost. A marker also stays if switching off seems to have
    # failed: switching on a radio that is on does no harm.
    # They are created again at the end in case the Mac goes back to sleep right
    # after logging in. A wakeup.sh that was started by the login may still be
    # running then, and it may just have removed them.
    if [ "$BT_ENABLED" == "1" ]; then
      case "$(bluetooth)" in
        1)
          # On the way to sleep macOS itself still has something to tell a
          # Bluetooth mouse or keyboard, which takes it about a second. If
          # Bluetooth goes off before that is done, macOS keeps waiting and only
          # sleeps after 30 seconds. The wait here costs nothing: once the lid is
          # closed, falling asleep takes about 5 seconds anyway.
          sleep 2
          touch "$BT_MARKER" && bluetooth 0 >/dev/null
          if [ "$(bluetooth)" == "0" ]; then
            log "sleepOff success"
          else
            log "sleepOff failed"
          fi
          touch "$BT_MARKER"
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
        touch "$WIFI_MARKER" && "$NETWORKSETUP" -setairportpower "$WIFI_IF" off
        if [ "$(wifi_power "$WIFI_IF")" == "Off" ]; then
          log "wifiSleepOff success"
        else
          log "wifiSleepOff failed"
        fi
        touch "$WIFI_MARKER"
      fi
    fi

    """ + scriptLogCleanup }

    private static var wakeScript: String { scriptPreamble + """

    # A marker is honored no matter what the settings say by now: it means
    # sleep.sh switched that radio off, and undoing that is always right.
    [ ! -f "$BT_MARKER" ] && [ ! -f "$WIFI_MARKER" ] && exit 0

    # Wi-Fi first -- rejoining a network is the slow part of waking up.
    # Right after waking up a radio may not be ready yet, hence the attempts. A
    # marker is only removed once its radio is confirmed on, so if they all
    # fail, the next wake tries again.
    if [ -f "$WIFI_MARKER" ]; then
      RESULT=failed
      for _ in 1 2 3; do
        WIFI_IF=$(wifi_interface)
        "$NETWORKSETUP" -setairportpower "$WIFI_IF" on
        if [ "$(wifi_power "$WIFI_IF")" == "On" ]; then
          rm -f "$WIFI_MARKER"
          RESULT=success
          break
        fi
        sleep 1
      done
      log "wifiWakeRestore $RESULT"
    fi

    if [ -f "$BT_MARKER" ]; then
      RESULT=failed
      for _ in 1 2 3; do
        bluetooth 1 >/dev/null
        if [ "$(bluetooth)" == "1" ]; then
          rm -f "$BT_MARKER"
          RESULT=success
          break
        fi
        sleep 1
      done
      log "wakeRestore $RESULT"
    fi

    """ + scriptLogCleanup }

    /// Not for sleep or wake, see checkBluetoothAccess().
    private static var accessScript: String { scriptPreamble + """

    # What macOS says about the access to Bluetooth. 0: the user hasn't been
    # asked yet, 1 and 2: no, 3: yes. This by itself doesn't make it ask.
    look_up() {
      ACCESS=$(/usr/bin/osascript -l JavaScript -e 'ObjC.import("CoreBluetooth"); $.CBManager.authorization' 2>/dev/null)
    }
    report() { echo "$1" > "$DATA_DIR/bluetooth_access"; }

    look_up
    case "$ACCESS" in
      1|2|3) ;;
      *)
        # This does, and it returns once the user has answered. After a minute
        # the script gives up waiting, but the question stays on the screen.
        exec 3< <("$BLUEUTIL" -p 2>/dev/null; echo)
        if ! read -r -t 1 STATE <&3; then
          report 0
          read -r -t 60 STATE <&3
        fi
        look_up
        # macOS 13 lets command line tools use Bluetooth without asking, and
        # goes on saying 0. If blueutil can tell the state, it has access.
        [ "${ACCESS:-0}" == "0" ] && [[ "$STATE" == [01] ]] && ACCESS=3
        ;;
    esac
    report "$ACCESS"

    """ }
}

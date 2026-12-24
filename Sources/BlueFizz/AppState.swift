import Foundation
import Combine

/// Not actor-isolated on purpose (unlike AppState itself) — it's a plain
/// compile-time constant that non-MainActor code (DependencyInstaller's
/// background install/uninstall work, the embedded shell scripts) needs to
/// reference without an `await` hop just to read a string literal.
///
/// Still the app's former name (see FormerApp), and it has to stay that way:
/// settings, permissions and the login item are all tied to it.
enum AppIdentifiers {
    static let bundleID = "com.zhipengtang.btsleepguard"
}

enum LogRetention: Int, CaseIterable, Identifiable {
    case off = 0
    case sevenDays = 7
    case thirtyDays = 30

    var id: Int { rawValue }
}

/// Central settings store. Anything the sleep/wake scripts (see
/// SleepWakeService) also need to read is persisted to UserDefaults under
/// `AppState.bundleID`, which they access via
/// `defaults read/write AppState.bundleID <key>`.
@MainActor
final class AppState: ObservableObject {
    static let shared = AppState()

    /// Must match Resources/Info.plist's CFBundleIdentifier and the bundle
    /// ID the shell scripts hardcode.
    static let bundleID = AppIdentifiers.bundleID

    private let defaults = UserDefaults.standard

    @Published var autoToggleEnabled: Bool {
        didSet { defaults.set(autoToggleEnabled, forKey: "bluetoothEnabled") }
    }
    @Published var findMyTradeoffAcknowledged: Bool {
        didSet { defaults.set(findMyTradeoffAcknowledged, forKey: "findMyAcknowledged") }
    }
    /// Independent of `autoToggleEnabled`, and off by default. Wi-Fi and
    /// Bluetooth share one combo chip (macOS reports wakes from either as
    /// `wifibt`), so Bluetooth-off alone doesn't stop the Wi-Fi half from
    /// waking the Mac — but taking a sleeping Mac fully offline costs more
    /// than turning Bluetooth off does, hence a separate opt-in.
    @Published var wifiAutoToggleEnabled: Bool {
        didSet { defaults.set(wifiAutoToggleEnabled, forKey: "wifiEnabled") }
    }
    @Published var wifiTradeoffAcknowledged: Bool {
        didSet { defaults.set(wifiTradeoffAcknowledged, forKey: "wifiAcknowledged") }
    }
    @Published var logRetention: LogRetention {
        didSet { defaults.set(logRetention.rawValue, forKey: "logRetentionDays") }
    }
    @Published var languagePreference: LanguagePreference {
        didSet { defaults.set(languagePreference.rawValue, forKey: "languagePreference") }
    }
    @Published var launchAtLoginEnabled: Bool = LaunchAtLogin.isEnabled

    /// Set by DependencyHealth's checks; not a user setting, just observed
    /// runtime state that drives the warning banner.
    @Published var dependenciesHealthy: Bool = true
    /// Likewise, for the note about ~/.sleep and ~/.wakeup.
    @Published var hasEditedLegacyScript: Bool = LegacySetup.hasEditedScript
    /// And for the note about BTSleepGuard.app.
    @Published var isFormerAppPresent: Bool = false
    @Published var isCheckingDependencies: Bool = false

    var resolvedLanguage: AppLanguage { languagePreference.resolve() }
    var strings: Strings { Loc.strings(for: resolvedLanguage) }

    var anyAutoToggleEnabled: Bool { autoToggleEnabled || wifiAutoToggleEnabled }

    private init() {
        // v0.1.0 called this setting "enabled". Its scripts still look for
        // that name and exit if it isn't there, so removing it is also what
        // switches off any of them that are still around (see LegacySetup).
        let hasSettingsFromV010 = defaults.object(forKey: "enabled") != nil
        if hasSettingsFromV010 {
            if defaults.object(forKey: "bluetoothEnabled") == nil {
                defaults.set(defaults.bool(forKey: "enabled"), forKey: "bluetoothEnabled")
            }
            defaults.removeObject(forKey: "enabled")
        }

        autoToggleEnabled = defaults.bool(forKey: "bluetoothEnabled")
        findMyTradeoffAcknowledged = defaults.bool(forKey: "findMyAcknowledged")
        wifiAutoToggleEnabled = defaults.bool(forKey: "wifiEnabled")
        wifiTradeoffAcknowledged = defaults.bool(forKey: "wifiAcknowledged")
        let retentionRaw = defaults.object(forKey: "logRetentionDays") as? Int ?? LogRetention.thirtyDays.rawValue
        logRetention = LogRetention(rawValue: retentionRaw) ?? .thirtyDays
        let prefRaw = defaults.string(forKey: "languagePreference") ?? LanguagePreference.system.rawValue
        languagePreference = LanguagePreference(rawValue: prefRaw) ?? .system

        // Make sure the retention default itself is persisted on first run,
        // since the shell scripts read this key directly and shouldn't have
        // to guess a fallback if it was never written.
        if defaults.object(forKey: "logRetentionDays") == nil {
            defaults.set(LogRetention.thirtyDays.rawValue, forKey: "logRetentionDays")
        }

        FormerApp.replace()
        isFormerAppPresent = FormerApp.isPresent

        // Every launch (including one right after the user quit, which
        // suspends automation below) means live enforcement should resume.
        defaults.set(false, forKey: "automationSuspended")

        if SleepWakeService.isInstalled {
            SleepWakeService.update()
        } else if hasSettingsFromV010 && LegacySetup.isPresent {
            // Updating from v0.1.0: they already went through setup, so
            // carry on where it left off instead of asking for it again. If
            // this fails, the health check notices and offers to fix it.
            if SleepWakeService.writeFiles() == nil { _ = SleepWakeService.start() }
        }
        Task { await LegacySetup.removeLeftovers() }

        WiFiBridge.restoreIfPending()
    }

    /// Not a user-facing setting — purely operational. sleepwatcher runs as
    /// its own launchd-supervised service independent of this app's
    /// process, so quitting alone wouldn't stop it from enforcing
    /// `autoToggleEnabled`. Quitting sets this flag so the scripts stand
    /// down while the app isn't running, WITHOUT touching autoToggleEnabled
    /// itself — so the toggle position the user left it in is exactly
    /// what's remembered (and resumed) next launch.
    func suspendAutomationForQuit() {
        defaults.set(true, forKey: "automationSuspended")
    }
}

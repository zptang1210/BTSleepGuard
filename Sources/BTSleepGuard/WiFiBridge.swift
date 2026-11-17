import CoreWLAN
import Foundation

/// The app-side half of the optional "auto-disable Wi-Fi" feature. The
/// actual sleep/wake toggling lives in ~/.sleep and ~/.wakeup (see
/// DependencyInstaller), which shell out to `networksetup`; this only
/// covers the one thing the app itself has to do: undo a Wi-Fi power-off
/// that the wake script never got the chance to undo.
enum WiFiBridge {
    /// Written by ~/.sleep right before it turns Wi-Fi off, removed by
    /// ~/.wakeup once Wi-Fi is back on. So unlike ~/.bluetooth_prev_state
    /// (which lingers), this file existing means exactly one thing: we
    /// switched Wi-Fi off and still owe the user a switch back on.
    static var pendingRestoreMarkerURL: URL {
        FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent(".wifi_prev_state")
    }

    /// Covers the cases where the Mac never ran ~/.wakeup after ~/.sleep
    /// turned Wi-Fi off — the battery died while asleep, a forced restart,
    /// sleepwatcher got killed — which would otherwise leave Wi-Fi off with
    /// nothing in the UI explaining why. The marker is only cleared once
    /// Wi-Fi is confirmed back on, so a failed attempt is retried by the
    /// next wake or app launch.
    static func restoreIfPending() {
        let fm = FileManager.default
        let marker = pendingRestoreMarkerURL
        guard fm.fileExists(atPath: marker.path),
              let interface = CWWiFiClient.shared().interface() else { return }
        if !interface.powerOn() {
            try? interface.setPower(true)
        }
        if interface.powerOn() {
            try? fm.removeItem(at: marker)
        }
    }
}

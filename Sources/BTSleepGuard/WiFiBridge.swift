import CoreWLAN
import Foundation

/// The app-side half of the optional "auto-disable Wi-Fi" feature. The
/// actual sleep/wake toggling lives in the scripts (see SleepWakeService),
/// which shell out to `networksetup`; this only covers the one thing the
/// app itself has to do: undo a Wi-Fi power-off that the wake script never
/// got the chance to undo.
enum WiFiBridge {
    /// Covers the cases where the Mac never ran wakeup.sh after sleep.sh
    /// turned Wi-Fi off — the battery died while asleep, a forced restart,
    /// sleepwatcher got killed — which would otherwise leave Wi-Fi off with
    /// nothing in the UI explaining why. The marker is only cleared once
    /// Wi-Fi is confirmed back on, so a failed attempt is retried by the
    /// next wake or app launch.
    static func restoreIfPending() {
        let fm = FileManager.default
        let marker = AppFiles.wifiMarker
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

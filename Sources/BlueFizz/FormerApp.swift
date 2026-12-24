import AppKit

/// Up to v0.1.0 the app was called BTSleepGuard. macOS still sees the same app,
/// because the bundle ID hasn't changed: settings, permissions and the login
/// item carry over. Finder goes by the file name though, so dragging
/// BlueFizz.app into Applications doesn't replace BTSleepGuard.app, it only
/// puts the new app next to it.
///
/// The two must not both stay in use. They share their settings, so Quit in the
/// old one suspends the automation (see AppState.suspendAutomationForQuit)
/// while this one goes on showing it as on, and v0.1.0's setup would put its
/// scripts back into ~/.sleep and ~/.wakeup.
///
/// The login item needs no help: macOS has one per bundle ID and points it at
/// whichever copy last asked for its status, which AppState does on launch.
enum FormerApp {
    static let name = "BTSleepGuard"

    /// Only the one that a drag to the same folder would have replaced if the
    /// name were still the same.
    private static var url: URL {
        Bundle.main.bundleURL.deletingLastPathComponent().appendingPathComponent("\(name).app")
    }

    static var isPresent: Bool {
        // Not Bundle(url:), which can return a cached bundle for an app that
        // is gone by now.
        let info = NSDictionary(contentsOf: url.appendingPathComponent("Contents/Info.plist"))
        return info?["CFBundleIdentifier"] as? String == AppIdentifiers.bundleID
            // Someone may have renamed this app to that. It isn't the old one.
            && info?["CFBundleExecutable"] as? String == name
    }

    /// Quits the old app and moves it to the Trash. If macOS doesn't allow the
    /// latter, `isPresent` stays true and the popover asks the user to do it.
    ///
    /// Any other copy that is running is quit as well, for the same reasons. It
    /// may have been opened from the disk image before the app was installed.
    static func replace() {
        let current = NSRunningApplication.current
        for app in NSRunningApplication.runningApplications(withBundleIdentifier: AppIdentifiers.bundleID)
        where app.processIdentifier != current.processIdentifier
            && (app.launchDate ?? .distantPast) < (current.launchDate ?? .now) {
            app.terminate()
        }
        if isPresent {
            try? FileManager.default.trashItem(at: url, resultingItemURL: nil)
        }
    }
}

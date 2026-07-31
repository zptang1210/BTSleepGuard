import ServiceManagement

/// Wraps SMAppService for the UI app itself only. This is independent of
/// sleepwatcher's own LaunchAgent (started via `brew services`), which
/// handles the core sleep/wake automation regardless of whether this app
/// is set to launch at login.
enum LaunchAtLogin {
    static var status: SMAppService.Status { SMAppService.mainApp.status }
    static var isEnabled: Bool { status == .enabled }
    static var needsApproval: Bool { status == .requiresApproval }

    static func setEnabled(_ enabled: Bool) throws {
        if enabled {
            if SMAppService.mainApp.status == .enabled { return }
            try SMAppService.mainApp.register()
        } else {
            try SMAppService.mainApp.unregister()
        }
    }
}

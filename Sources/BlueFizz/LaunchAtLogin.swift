import ServiceManagement

/// Wraps SMAppService for the UI app itself only. The background service has a
/// LaunchAgent of its own (see SleepWakeService), but it switches nothing off
/// unless the app is running. So this is what keeps the switches working after
/// a restart without the user having to open the app.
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

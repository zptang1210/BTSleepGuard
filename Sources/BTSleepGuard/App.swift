import SwiftUI

@main
struct BTSleepGuardApp: App {
    @ObservedObject private var state = AppState.shared

    var body: some Scene {
        MenuBarExtra {
            MenuBarPopoverView()
        } label: {
            MenuBarIconView(state: state)
        }
        .menuBarExtraStyle(.window)

        // A real window (standard title bar + close button), not a sheet
        // hanging off the borderless menu bar popover — opened via
        // openWindow(id: "log") from MenuBarPopoverView.
        Window(state.strings.logWindowTitle, id: "log") {
            LogWindowView()
        }
        .defaultSize(width: 480, height: 380)

        Window(state.strings.language, id: "language") {
            LanguageWindowView()
        }
        .windowResizability(.contentSize)
    }
}

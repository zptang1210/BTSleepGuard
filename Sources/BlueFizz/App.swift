import SwiftUI

@main
struct BlueFizzApp: App {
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
        .commands {
            // ⌘Q in one of the windows. The standard command would only end the
            // app, and leave settings behind if it has just been uninstalled.
            CommandGroup(replacing: .appTermination) {
                Button(state.strings.quit) { state.quit() }
                    .keyboardShortcut("q")
            }
        }

        Window(state.strings.language, id: "language") {
            LanguageWindowView()
        }
        .windowResizability(.contentSize)
    }
}

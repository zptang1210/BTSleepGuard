import SwiftUI
import AppKit

/// Keeps the same glyph at all times (no swapping between different shapes
/// for routine on/off state — that state lives in the popover). The only
/// visual change is tinting red when a dependency is broken, since that's
/// the one thing worth noticing without opening the popover.
struct MenuBarIconView: View {
    @ObservedObject var state: AppState

    // isTemplate = true makes AppKit/SwiftUI treat the PNG's alpha shape as
    // a mask and recolor it to match the menu bar's current appearance
    // (light/dark) and any .foregroundStyle override — same convention
    // every other menu bar icon on macOS follows, custom or SF Symbol.
    private static let icon: NSImage = {
        let path = Bundle.main.path(forResource: "MenuBarIcon", ofType: "png")
        let image = path.flatMap { NSImage(contentsOfFile: $0) } ?? NSImage()
        image.isTemplate = true
        // NSStatusItem/MenuBarExtra size template images off NSImage.size
        // directly, not off SwiftUI's .frame() — without this it renders
        // at the PNG's native pixel size (hundreds of points), not the
        // ~18pt menu bar convention.
        image.size = NSSize(width: 20, height: 20)
        return image
    }()

    var body: some View {
        Image(nsImage: Self.icon)
            .renderingMode(.template)
            .resizable()
            .aspectRatio(contentMode: .fit)
            .frame(width: 20, height: 20)
            .foregroundStyle(state.dependenciesHealthy ? AnyShapeStyle(.primary) : AnyShapeStyle(.red))
    }
}

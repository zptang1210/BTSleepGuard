import SwiftUI
import AppKit

/// Shows at a glance what the next sleep will turn off: the Bluetooth sign
/// and the Wi-Fi sign next to it are each solid while their switch is on and
/// gray while it is off. The whole icon turns red when something keeps them from
/// working, since that's worth noticing without opening the popover.
struct MenuBarIconView: View {
    @ObservedObject var state: AppState

    var body: some View {
        Image(nsImage: MenuBarIcon.image(
            bluetooth: state.autoToggleEnabled,
            wifi: state.wifiAutoToggleEnabled,
            broken: state.needsAttention
        ))
    }
}

/// MenuBarIcon.png has the laptop and the Bluetooth sign; the Wi-Fi sign is
/// added here. Coordinates are points in a 20 x 20 box with y pointing down.
enum MenuBarIcon {
    private static let drawing: NSImage = {
        let path = Bundle.main.path(forResource: "MenuBarIcon", ofType: "png")
        return path.flatMap { NSImage(contentsOfFile: $0) } ?? NSImage()
    }()

    /// Runs around the Bluetooth sign. The sign doesn't touch the laptop, so
    /// this is enough to fade it on its own.
    private static let signOutline: [(x: Double, y: Double)] = [
        (10.6, 6.92), (11.2, 6.92), (13.02, 8.8), (13.02, 12.8), (11.5, 14.44), (11.2, 14.62),
        (10.3, 14.62), (10.12, 14.44), (8.5, 13), (8.4, 12), (8.24, 9.1), (8.3, 8.92),
    ]

    static func image(bluetooth: Bool, wifi: Bool, broken: Bool) -> NSImage {
        let image = NSImage(size: NSSize(width: 20, height: 20), flipped: true) { frame in
            guard let context = NSGraphicsContext.current else { return false }
            let gray = 0.4
            context.imageInterpolation = .medium // what macOS uses for the plain picture; .high makes thin lines paler
            context.cgContext.beginTransparencyLayer(auxiliaryInfo: nil)
            drawing.draw(in: frame, from: .zero, operation: .sourceOver, fraction: 1, respectFlipped: true, hints: nil)

            if !bluetooth {
                let sign = NSBezierPath()
                sign.move(to: NSPoint(x: signOutline[0].x, y: signOutline[0].y))
                signOutline.dropFirst().forEach { sign.line(to: NSPoint(x: $0.x, y: $0.y)) }
                sign.close()
                NSColor.black.withAlphaComponent(gray).set()
                context.compositingOperation = .destinationIn
                sign.fill()
                context.compositingOperation = .sourceOver
            }

            // A Wi-Fi sign on its side: a dot and two arcs.
            NSColor.black.withAlphaComponent(wifi ? 1 : gray).set()
            let center = NSPoint(x: 14.5, y: 11.5)
            NSBezierPath(ovalIn: NSRect(x: center.x - 0.5, y: center.y - 0.5, width: 1, height: 1)).fill()
            for (radius, spread) in [(1.75, 44.0), (3.25, 38.0)] {
                let arc = NSBezierPath()
                arc.appendArc(withCenter: center, radius: radius, startAngle: -spread, endAngle: spread)
                arc.lineWidth = 0.62
                arc.lineCapStyle = .round
                arc.stroke()
            }

            if broken {
                NSColor.systemRed.set()
                frame.fill(using: .sourceIn)
            }
            context.cgContext.endTransparencyLayer()
            return true
        }
        // macOS uses only the opacity of a template image and picks the color
        // itself, to go with a light or dark menu bar. That also means it
        // ignores a .foregroundStyle here, so the red one can't be a template.
        image.isTemplate = !broken
        return image
    }
}

import Foundation

/// Thin wrapper around the `blueutil` CLI. Deliberately does NOT touch any
/// private IOBluetooth API directly — blueutil owns that risk. This is only
/// used internally (dependency health checks, uninstall's restore-before-
/// removing step); there is no user-facing manual toggle button.
enum BlueutilBridge {
    static let path = "/opt/homebrew/bin/blueutil"

    static var isInstalled: Bool {
        FileManager.default.isExecutableFile(atPath: path)
    }

    /// Returns true/false for on/off, or nil if blueutil couldn't be run or
    /// returned something unparseable.
    static func isPoweredOn() -> Bool? {
        guard let output = run(["-p"]) else { return nil }
        let trimmed = output.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed == "1" { return true }
        if trimmed == "0" { return false }
        return nil
    }

    @discardableResult
    static func setPowered(_ on: Bool) -> Bool {
        run(["-p", on ? "1" : "0"]) != nil
    }

    @discardableResult
    private static func run(_ arguments: [String]) -> String? {
        guard isInstalled else { return nil }
        let process = Process()
        process.executableURL = URL(fileURLWithPath: path)
        process.arguments = arguments
        let pipe = Pipe()
        process.standardOutput = pipe
        process.standardError = Pipe()
        do {
            try process.run()
            process.waitUntilExit()
            guard process.terminationStatus == 0 else { return nil }
            let data = pipe.fileHandleForReading.readDataToEndOfFile()
            return String(data: data, encoding: .utf8)
        } catch {
            return nil
        }
    }
}

import Foundation

enum CommandLineTool {
    /// Runs a program to its end. Returns nil if that went well, otherwise what
    /// it printed as the error.
    @discardableResult
    static func run(_ path: String, _ arguments: [String], environment: [String: String] = [:]) -> String? {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: path)
        process.arguments = arguments
        process.environment = ProcessInfo.processInfo.environment.merging(environment) { $1 }
        process.standardInput = FileHandle.nullDevice
        // Not a pipe, because nobody would read it: once a pipe is full, the
        // program at the other end waits forever. brew prints that much when
        // it updates itself first.
        process.standardOutput = FileHandle.nullDevice
        let errorPipe = Pipe()
        process.standardError = errorPipe
        do {
            try process.run()
        } catch {
            return error.localizedDescription
        }
        // For the same reason this is read before waiting for the end.
        let errorText = String(decoding: errorPipe.fileHandleForReading.readDataToEndOfFile(), as: UTF8.self)
        process.waitUntilExit()
        guard process.terminationStatus != 0 else { return nil }
        return errorText.isEmpty ? "exit code \(process.terminationStatus)" : errorText
    }
}

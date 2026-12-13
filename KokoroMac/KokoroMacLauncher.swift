import Foundation
import SwiftUI

@main
struct KokoroMacLauncher {
    static func main() {
        let arguments = Array(CommandLine.arguments.dropFirst()).filter { !$0.hasPrefix("-psn_") }
        guard !arguments.isEmpty else {
            KokoroMacApp.main()
            return
        }

        guard let script = Bundle.main.url(forResource: "kokoro_cli", withExtension: "py") else {
            fputs("KokoroMac: command-line resources are missing from the app bundle.\n", stderr)
            exit(1)
        }
        let baseDir = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent(".KokoroMac")
        let version = SetupManager.activeVersion(in: baseDir)
        let python = baseDir.appendingPathComponent(SetupManager.environmentName(for: version)).appendingPathComponent("bin/python")
        let isHelp = arguments.contains("-h") || arguments.contains("--help")
        guard FileManager.default.isExecutableFile(atPath: python.path) || isHelp else {
            fputs("KokoroMac: Python environment not found. Launch the app and complete setup first.\n", stderr)
            exit(1)
        }
        let process = Process()
        process.executableURL = FileManager.default.isExecutableFile(atPath: python.path) ? python : URL(fileURLWithPath: "/usr/bin/python3")
        process.arguments = [script.path] + arguments
        process.standardInput = FileHandle.standardInput
        process.standardOutput = FileHandle.standardOutput
        process.standardError = FileHandle.standardError
        do {
            try process.run()
            process.waitUntilExit()
            exit(process.terminationReason == .exit ? process.terminationStatus : 1)
        } catch {
            fputs("KokoroMac: could not start Python: \(error.localizedDescription)\n", stderr)
            exit(1)
        }
    }
}

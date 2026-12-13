import Foundation
import Combine

class SetupManager: ObservableObject {
    static let supportedVersions = ["3.10", "3.11", "3.12"]
    static let defaultVersion = "3.12"

    static func activeVersion(in baseDir: URL) -> String {
        let saved = (try? String(contentsOf: baseDir.appendingPathComponent("python-version"), encoding: .utf8))?.trimmingCharacters(in: .whitespacesAndNewlines)
        return (saved?.range(of: #"^3\.\d+$"#, options: .regularExpression) != nil) ? saved! : defaultVersion
    }

    static func environmentName(for version: String) -> String {
        "Python" + version.replacingOccurrences(of: ".", with: "")
    }

    @Published var selectedPythonVersion = SetupManager.defaultVersion
    @Published var detectedPythons: [String: String] = [:]
    @Published var isDetectingPython = false
    @Published var canReturnToApp = false
    @Published var isSetupComplete = false
    @Published var isInstalling = false
    @Published var statusMessage = "Ready for setup."
    @Published var progress: Double = 0.0
    
    let baseDir: URL

    init(baseDir: URL = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent(".KokoroMac")) {
        self.baseDir = baseDir
        selectedPythonVersion = Self.activeVersion(in: baseDir)
        if !Self.supportedVersions.contains(selectedPythonVersion) && !isEnvironmentReady(for: selectedPythonVersion) {
            selectedPythonVersion = Self.defaultVersion
        }
        checkIfAlreadyInstalled()
        refreshPythonInstallations()
    }

    var availableVersions: [String] {
        let versions = Self.supportedVersions + (isEnvironmentReady(for: selectedPythonVersion) ? [selectedPythonVersion] : [])
        return Array(Set(versions)).sorted { $0.compare($1, options: .numeric) == .orderedAscending }
    }

    func isEnvironmentReady(for version: String) -> Bool {
        let env = baseDir.appendingPathComponent(Self.environmentName(for: version))
        return FileManager.default.isExecutableFile(atPath: env.appendingPathComponent("bin/python").path)
            && FileManager.default.fileExists(atPath: env.appendingPathComponent(".setup-chinese-v1").path)
            && FileManager.default.fileExists(atPath: baseDir.appendingPathComponent("server.py").path)
            && FileManager.default.fileExists(atPath: baseDir.appendingPathComponent("Cache").path)
    }

    func beginChangingPython() {
        selectedPythonVersion = Self.activeVersion(in: baseDir)
        statusMessage = "Ready for setup."
        progress = 0
        canReturnToApp = true
        isSetupComplete = false
        refreshPythonInstallations()
    }

    func returnToApp() {
        guard canReturnToApp && !isInstalling else { return }
        selectedPythonVersion = Self.activeVersion(in: baseDir)
        canReturnToApp = false
        isSetupComplete = true
    }

    func refreshPythonInstallations() {
        guard !isDetectingPython else { return }
        isDetectingPython = true
        DispatchQueue.global(qos: .userInitiated).async {
            let found = Self.detectPythonInstallations()
            DispatchQueue.main.async {
                self.detectedPythons = found
                self.isDetectingPython = false
            }
        }
    }

    static func detectPythonInstallations() -> [String: String] {
        let fm = FileManager.default
        let home = fm.homeDirectoryForCurrentUser.path
        var directories = (ProcessInfo.processInfo.environment["PATH"] ?? "").split(separator: ":").map(String.init)
        directories += ["/opt/homebrew/bin", "/usr/local/bin", "/usr/bin", "\(home)/.local/bin"]
        for root in ["/opt/homebrew/opt", "/usr/local/opt"] {
            for name in (try? fm.contentsOfDirectory(atPath: root)) ?? [] where name.hasPrefix("python@") {
                directories.append("\(root)/\(name)/bin")
            }
        }
        directories += ["\(home)/miniconda3/bin", "\(home)/anaconda3/bin"]
        for root in ["\(home)/.pyenv/versions", "\(home)/miniconda3/envs", "\(home)/anaconda3/envs", "/Library/Frameworks/Python.framework/Versions"] {
            for name in (try? fm.contentsOfDirectory(atPath: root)) ?? [] {
                directories.append("\(root)/\(name)/bin")
            }
        }
        var found: [String: String] = [:]
        var seen = Set<String>()
        for directory in directories where !directory.isEmpty {
            let names = ((try? fm.contentsOfDirectory(atPath: directory)) ?? []).filter {
                $0 == "python3" || $0.range(of: #"^python3\.\d+$"#, options: .regularExpression) != nil
            }.sorted()
            for name in names {
                let path = URL(fileURLWithPath: directory).appendingPathComponent(name).path
                let resolved = URL(fileURLWithPath: path).resolvingSymlinksInPath().path
                guard seen.insert(resolved).inserted, fm.isExecutableFile(atPath: path) else { continue }
                let process = Process()
                process.executableURL = URL(fileURLWithPath: path)
                process.arguments = ["-c", "import sys, platform; print('%d.%d %s' % (*sys.version_info[:2], platform.machine()))"]
                let output = Pipe()
                process.standardOutput = output
                process.standardError = FileHandle.nullDevice
                do {
                    try process.run()
                    let data = output.fileHandleForReading.readDataToEndOfFile()
                    process.waitUntilExit()
                    let parts = (String(data: data, encoding: .utf8) ?? "").split(whereSeparator: \.isWhitespace)
                    guard process.terminationStatus == 0, parts.count == 2, parts[1] == "arm64" else { continue }
                    let version = String(parts[0])
                    if found[version] == nil { found[version] = path }
                } catch { continue }
            }
        }
        return found
    }

    
    private func checkIfAlreadyInstalled() {
        let pythonEnv = baseDir.appendingPathComponent(Self.environmentName(for: selectedPythonVersion))
        let pythonBin = pythonEnv.appendingPathComponent("bin/python").path
        let serverScript = baseDir.appendingPathComponent("server.py").path
        let cacheDir = baseDir.appendingPathComponent("Cache").path
        let setupMarker = pythonEnv.appendingPathComponent(".setup-chinese-v1").path
        
        if FileManager.default.fileExists(atPath: pythonBin) &&
           FileManager.default.fileExists(atPath: serverScript) &&
           FileManager.default.fileExists(atPath: cacheDir) &&
           FileManager.default.fileExists(atPath: setupMarker) {
            print("🚀 [SetupManager] Existing installation found. Skipping setup.")
            isSetupComplete = true
        }
    }
    
    private func isInternetAvailable() async -> Bool {
        let url = URL(string: "https://huggingface.co")!
        var request = URLRequest(url: url)
        request.timeoutInterval = 5.0
        request.httpMethod = "HEAD"
        
        do {
            let (_, response) = try await URLSession.shared.data(for: request)
            return (response as? HTTPURLResponse)?.statusCode == 200
        } catch {
            return false
        }
    }
    
    private func ensureHomebrewInstalled() -> String? {
        let brewPaths = ["/opt/homebrew/bin/brew", "/usr/local/bin/brew"]
        for path in brewPaths {
            if FileManager.default.fileExists(atPath: path) {
                return path
            }
        }
        return nil
    }
    
    func runSetup() {
        let version = selectedPythonVersion
        guard !isDetectingPython, Self.supportedVersions.contains(version) || isEnvironmentReady(for: version) else { return }
        if isEnvironmentReady(for: version) {
            do {
                try version.write(to: baseDir.appendingPathComponent("python-version"), atomically: true, encoding: .utf8)
                canReturnToApp = false
                isSetupComplete = true
            } catch { statusMessage = "⚠️ Could not activate Python: \(error.localizedDescription)" }
            return
        }
        let detectedPython = detectedPythons[version]
        isInstalling = true
        print("🚀 [SetupManager] Starting setup process...")
        
        Task {
            if !(await isInternetAvailable()) {
                await updateStatus("⚠️ Internet connection required.\nPlease connect to Wi-Fi and tap 'Retry Setup'.", progress: 0.0)
                DispatchQueue.main.async { self.isInstalling = false }
                return
            }
            
            await updateStatus("Checking prerequisites...", progress: 0.05)
            guard let brewPath = ensureHomebrewInstalled() else {
                await updateStatus("⚠️ Homebrew not found.\n\nPlease install Homebrew first via Terminal:\n/bin/bash -c \"$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)\"\n\nThen restart KokoroMac.", progress: 0.0)
                DispatchQueue.main.async { self.isInstalling = false }
                return
            }
            
            do {
                await updateStatus("Preparing directories...", progress: 0.1)
                let subDirs = [Self.environmentName(for: version), "Models", "Cache", "Temp"]
                if !FileManager.default.fileExists(atPath: baseDir.path) {
                    try FileManager.default.createDirectory(at: baseDir, withIntermediateDirectories: true)
                }
                for dir in subDirs {
                    let path = baseDir.appendingPathComponent(dir)
                    if !FileManager.default.fileExists(atPath: path.path) {
                        try FileManager.default.createDirectory(at: path, withIntermediateDirectories: true)
                    }
                }
                 
                await updateStatus("Installing Python \(version) and espeak-ng...", progress: 0.2)
                let brewPrefix = URL(fileURLWithPath: brewPath).deletingLastPathComponent().deletingLastPathComponent()
                let brewPython = brewPrefix.appendingPathComponent("opt/python@\(version)/bin/python\(version)").path
                let frameworkPython = "/usr/local/bin/python\(version)"
                let existingPython = detectedPython ?? [brewPython, frameworkPython].first { FileManager.default.isExecutableFile(atPath: $0) }
                let formulae = existingPython == nil ? "python@\(version) espeak-ng" : "espeak-ng"
                try await runShellCommand("'\(brewPath)' install \(formulae)")
                let actualPython = existingPython ?? brewPython

                await updateStatus("Setting up Python environment...", progress: 0.4)
                let pythonEnv = baseDir.appendingPathComponent(Self.environmentName(for: version))
                let pythonBin = pythonEnv.appendingPathComponent("bin/python").path

                if !FileManager.default.fileExists(atPath: pythonBin) {
                    try await runShellCommand("\(Self.shellQuote(actualPython)) -m venv \(Self.shellQuote(pythonEnv.path))")
                }
                
                await updateStatus("Installing AI dependencies (This may take a few minutes)...", progress: 0.5)
                let pipPath = pythonEnv.appendingPathComponent("bin/pip").path
                try await runShellCommand("'\(pipPath)' install --upgrade pip")
                
                // FIX: Added numpy explicitly to ensure it is available for audio silence generation
                try await runShellCommand("'\(pipPath)' install 'kokoro>=0.9.2' 'misaki[zh]>=0.8.2' soundfile torch fastapi uvicorn pydantic huggingface_hub spacy numpy")
                
                await updateStatus("Downloading AI models for offline use...", progress: 0.7)
                let hfHome = baseDir.appendingPathComponent("Cache").path
                let downloadScript = """
                import os
                import sys
                
                cache_dir = sys.argv[1] if len(sys.argv) > 1 else os.path.expanduser('~/.KokoroMac/Cache')
                os.environ['HF_HOME'] = cache_dir
                
                print("Downloading Kokoro-82M weights and voices...")
                from huggingface_hub import snapshot_download
                snapshot_download(repo_id='hexgrad/Kokoro-82M', repo_type='model')
                print("Downloading Mandarin model and voices...")
                snapshot_download(repo_id='hexgrad/Kokoro-82M-v1.1-zh', repo_type='model', allow_patterns=['config.json', '*.pth', 'voices/*.pt'])
                
                print("Downloading spaCy en_core_web_sm...")
                import spacy
                spacy.cli.download('en_core_web_sm')
                
                print("All models downloaded successfully.")
                """
                
                let tempScriptPath = baseDir.appendingPathComponent("download_models.py").path
                try downloadScript.write(toFile: tempScriptPath, atomically: true, encoding: .utf8)
                try await runShellCommand("'\(pythonBin)' '\(tempScriptPath)' '\(hfHome)'")
                try? FileManager.default.removeItem(atPath: tempScriptPath)
                
                await updateStatus("Configuring local server...", progress: 0.9)
                let scriptPath = baseDir.appendingPathComponent("server.py")
                try pythonServerScript.write(to: scriptPath, atomically: true, encoding: .utf8)
                
                try "complete\n".write(to: pythonEnv.appendingPathComponent(".setup-complete"), atomically: true, encoding: .utf8)
                try "complete\n".write(to: pythonEnv.appendingPathComponent(".setup-chinese-v1"), atomically: true, encoding: .utf8)
                try version.write(to: baseDir.appendingPathComponent("python-version"), atomically: true, encoding: .utf8)
                await updateStatus("Setup Complete!", progress: 1.0)
                DispatchQueue.main.async {
                    self.canReturnToApp = false
                    self.isSetupComplete = true
                    self.isInstalling = false
                    AppVersion.markInstalled() // NEW: Mark version on fresh install too
                }
                 
            } catch {
                print("❌ [SetupManager] FATAL ERROR: \(error.localizedDescription)")
                await updateStatus("⚠️ Setup failed.\n\nPlease ensure you have a stable internet connection and try again.\n\nError: \(error.localizedDescription)", progress: 0.0)
                DispatchQueue.main.async { self.isInstalling = false }
            }
        }
    }
    
    private static func shellQuote(_ value: String) -> String {
        "'" + value.replacingOccurrences(of: "'", with: "'\\''") + "'"
    }

    private func updateStatus(_ msg: String, progress: Double) async {
        await MainActor.run {
            self.statusMessage = msg
            self.progress = progress
        }
    }
    
    private func runShellCommand(_ command: String) async throws {
        print("▶️ [EXEC] Running command: \(command)")
        
        return try await withCheckedThrowingContinuation { continuation in
            let task = Process()
            task.launchPath = "/bin/zsh"
            task.arguments = ["-c", command]
            
            var env = ProcessInfo.processInfo.environment
            env["PATH"] = "/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin"
            task.environment = env
            
            let outputPipe = Pipe()
            let errorPipe = Pipe()
            task.standardOutput = outputPipe
            task.standardError = errorPipe
            
            outputPipe.fileHandleForReading.readabilityHandler = { handle in
                let data = handle.availableData
                if !data.isEmpty, let output = String(data: data, encoding: .utf8) {
                    print("   [STDOUT] \(output.trimmingCharacters(in: .whitespacesAndNewlines))")
                }
            }
            
            errorPipe.fileHandleForReading.readabilityHandler = { handle in
                let data = handle.availableData
                if !data.isEmpty, let output = String(data: data, encoding: .utf8) {
                    print("   [STDERR] \(output.trimmingCharacters(in: .whitespacesAndNewlines))")
                }
            }
            
            task.terminationHandler = { process in
                outputPipe.fileHandleForReading.readabilityHandler = nil
                errorPipe.fileHandleForReading.readabilityHandler = nil
                
                if process.terminationStatus == 0 {
                    print("✅ [EXEC] Command succeeded.")
                    continuation.resume()
                } else {
                    let errorMsg = "Command exited with status \(process.terminationStatus)."
                    print("❌ [EXEC] \(errorMsg)")
                    continuation.resume(throwing: NSError(domain: "SetupError", code: Int(process.terminationStatus), userInfo: [NSLocalizedDescriptionKey: errorMsg]))
                }
            }
            
            do { try task.run() } catch { continuation.resume(throwing: error) }
        }
    }
}

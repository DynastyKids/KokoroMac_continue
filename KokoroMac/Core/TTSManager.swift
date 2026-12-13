import Foundation
import Combine

struct GeneratedAudio {
    let url: URL
    let voice: Voice
    let speed: Double

    func save(to directory: URL, player: Int, date: Date = Date()) throws -> URL {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd-HH-mm-ss"
        let safeVoice = voice.id.replacingOccurrences(of: "[^A-Za-z0-9_-]", with: "_", options: .regularExpression)
        let speedLabel = String(format: "%.1fx", locale: Locale(identifier: "en_US_POSIX"), speed)
        let name = "\(formatter.string(from: date))-\(safeVoice)-\(speedLabel)-p\(player).wav"
        let destination = directory.appendingPathComponent(name)
        try FileManager.default.copyItem(at: url, to: destination)
        return destination
    }
}

class TTSManager: ObservableObject {
    @Published var isGenerating = false
    @Published var firstAudio: GeneratedAudio?
    @Published var secondAudio: GeneratedAudio?
    @Published var errorMessage: String?
    @Published var isServerReady = false
    @Published var modelsLoaded = true
    
    private var serverProcess: Process?
    private var readinessTimer: Timer?
    let baseDir = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent(".KokoroMac")
    
    func startServer() {
        // NEW: Run migration before killing old processes
        performMigrationIfNeeded()
        
        // Kill zombie servers (existing code)
        let killTask = Process()
        killTask.launchPath = "/bin/sh"
        killTask.arguments = ["-c", "lsof -ti:8080 | xargs kill -9 2>/dev/null || true"]
        try? killTask.run()
        killTask.waitUntilExit()

        let version = SetupManager.activeVersion(in: baseDir)
        let pythonPath = baseDir.appendingPathComponent(SetupManager.environmentName(for: version)).appendingPathComponent("bin/python").path
        let scriptPath = baseDir.appendingPathComponent("server.py").path
        
        try? pythonServerScript.write(toFile: scriptPath, atomically: true, encoding: .utf8)
        
        guard FileManager.default.fileExists(atPath: pythonPath) else { return }

        serverProcess = Process()
        serverProcess?.executableURL = URL(fileURLWithPath: pythonPath)
        serverProcess?.arguments = [scriptPath]
         
        var env = ProcessInfo.processInfo.environment
        env["HF_HOME"] = baseDir.appendingPathComponent("Cache").path
        
        // CRITICAL: Force offline mode to prevent HF Hub warnings and ensure offline functionality
        env["HF_HUB_OFFLINE"] = "1"
        env["TRANSFORMERS_OFFLINE"] = "1"
        
        env["PATH"] = "/opt/homebrew/bin:" + (env["PATH"] ?? "")
        serverProcess?.environment = env
        
        let pipe = Pipe()
        serverProcess?.standardOutput = pipe
        serverProcess?.standardError = pipe
        pipe.fileHandleForReading.readabilityHandler = { handle in
            let data = handle.availableData
            if !data.isEmpty, let output = String(data: data, encoding: .utf8) {
                print("🐍 [Server] \(output.trimmingCharacters(in: .whitespacesAndNewlines))")
            }
        }
        
        do {
            try serverProcess?.run()
            startHealthCheck()
        } catch {
            print("❌ [TTSManager] Failed to start TTS server: \(error)")
        }
    }
    
    private func startHealthCheck() {
        isServerReady = false
        readinessTimer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] timer in
            guard let self = self else { timer.invalidate(); return }
            let url = URL(string: "http://127.0.0.1:8080/health")!
            URLSession.shared.dataTask(with: url) { data, response, error in
                if let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode == 200 {
                    DispatchQueue.main.async {
                        self.isServerReady = true
                        self.readinessTimer?.invalidate()
                        print("✅ [TTSManager] Server is ready.")
                    }
                }
            }.resume()
        }
    }
    
    func stopServer() {
        readinessTimer?.invalidate()
        serverProcess?.terminate()
    }
    
    func ensureModelsLoaded() {
        if !modelsLoaded {
            let url = URL(string: "http://127.0.0.1:8080/health")!
            URLSession.shared.dataTask(with: url) { _, _, _ in
                DispatchQueue.main.async { self.modelsLoaded = true }
            }.resume()
        }
    }
    
    func performMigrationIfNeeded() {
        guard AppVersion.needsMigration() else { return }
        
        print("🔄 [TTSManager] Detected version upgrade. Migrating server script...")
        
        let serverScriptURL = baseDir.appendingPathComponent("server.py")
        
        // Only rewrite server.py, preserve Cache/, Models/, Temp/
        do {
            if FileManager.default.fileExists(atPath: serverScriptURL.path) {
                try FileManager.default.removeItem(at: serverScriptURL)
                print("🗑️ [Migration] Removed outdated server.py")
            }
            try pythonServerScript.write(to: serverScriptURL, atomically: true, encoding: .utf8)
            print("✅ [Migration] Wrote updated server.py with exact-pause logic")
            AppVersion.markInstalled()
        } catch {
            print("⚠️ [Migration] Failed to update server.py: \(error.localizedDescription)")
            // Don't block app launch; let health check fail gracefully
        }
    }
     
    func generateSpeech(text: String, voice: Voice, secondVoice: Voice?, firstSpeed: Double, secondSpeed: Double) {
        guard !isGenerating else { return }
        ensureModelsLoaded()
        isGenerating = true
        errorMessage = nil
        firstAudio = nil
        secondAudio = nil

        Task { @MainActor in
            defer { isGenerating = false }
            do {
                let url = try await generateAudio(text: text, voice: voice, speed: firstSpeed)
                firstAudio = GeneratedAudio(url: url, voice: voice, speed: firstSpeed)
            } catch {
                errorMessage = "Player 1: \(error.localizedDescription)"
                return
            }
            if let secondVoice {
                do {
                    let url = try await generateAudio(text: text, voice: secondVoice, speed: secondSpeed)
                    secondAudio = GeneratedAudio(url: url, voice: secondVoice, speed: secondSpeed)
                } catch {
                    errorMessage = "Player 2: \(error.localizedDescription)"
                }
            }
        }
    }

    private func generateAudio(text: String, voice: Voice, speed: Double) async throws -> URL {
        var request = URLRequest(url: URL(string: "http://127.0.0.1:8080/generate")!)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.timeoutInterval = 60 * 60
        request.httpBody = try JSONSerialization.data(withJSONObject: [
            "text": text, "voice": voice.id, "lang_code": voice.langCode,
            "file_id": UUID().uuidString, "speed": speed
        ])
        let config = URLSessionConfiguration.default
        config.timeoutIntervalForRequest = 60 * 60
        config.timeoutIntervalForResource = 60 * 60 * 6
        let session = URLSession(configuration: config)
        defer { session.finishTasksAndInvalidate() }
        let (data, response) = try await session.data(for: request)
        let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any]
        guard let path = json?["file"] as? String else {
            let status = (response as? HTTPURLResponse)?.statusCode ?? 0
            let detail = json?["detail"] as? String ?? "Unexpected response"
            throw NSError(domain: "KokoroMac", code: status,
                          userInfo: [NSLocalizedDescriptionKey: "Generation failed (\(status)): \(detail)"])
        }
        return URL(fileURLWithPath: path)
    }
}

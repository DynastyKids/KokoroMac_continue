import SwiftUI
import AppKit

struct SetupWizardView: View {
    @ObservedObject var setupManager: SetupManager
    
    // Detects if the setup failed or requires user action (like connecting to Wi-Fi or installing Homebrew)
    private var hasError: Bool {
        let msg = setupManager.statusMessage.lowercased()
        return !setupManager.isInstalling && (msg.contains("failed") || msg.contains("required") || msg.contains("not found") || msg.contains("⚠️"))
    }
    
    // Dynamically changes button text based on state
    private var buttonText: String {
        if setupManager.isEnvironmentReady(for: setupManager.selectedPythonVersion) { return "Use This Python" }
        return hasError ? "Retry Setup" : "Start Setup"
    }
    
    // Colors the status text red if it's an error/warning
    private var statusColor: Color {
        let msg = setupManager.statusMessage
        if msg.contains("⚠️") || msg.lowercased().contains("failed") || msg.lowercased().contains("not found") {
            return .red
        }
        return .secondary
    }
    
    var body: some View {
        VStack(spacing: 32) {
            Spacer()
            
            // 1. App Logo
            if let nsImage = NSImage(named: "AppIcon") {
                Image(nsImage: nsImage)
                    .resizable()
                    .scaledToFit()
                    .frame(width: 120, height: 120)
                    .cornerRadius(24)
                    .shadow(color: .black.opacity(0.2), radius: 10, x: 0, y: 5)
            } else {
                // Fallback if AppIcon is missing from Assets
                Image(systemName: "waveform.circle.fill")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 120, height: 120)
                    .foregroundColor(.blue)
            }
            
            // 2. Welcome Text
            VStack(spacing: 12) {
                Text("Welcome to KokoroMac")
                    .font(.system(size: 36, weight: .bold))
                
                Text("Set up or update the local speech engine, including English and Mandarin models. An internet connection is required for this download.")
                    .multilineTextAlignment(.center)
                    .foregroundColor(.secondary)
                    .font(.title3)
                    .frame(maxWidth: 550)
            }
            
            Spacer()
            
            // 3. Status / Action Area
            VStack(spacing: 24) {
                if setupManager.isInstalling {
                    VStack(spacing: 16) {
                        ProgressView(value: setupManager.progress, total: 1.0)
                            .progressViewStyle(.linear)
                            .frame(width: 450)
                        
                        Text(setupManager.statusMessage)
                            .font(.callout)
                            .foregroundColor(statusColor)
                            .multilineTextAlignment(.center)
                            .frame(maxWidth: 550, minHeight: 60)
                            .animation(.easeInOut(duration: 0.2), value: setupManager.statusMessage)
                    }
                } else {
                    VStack(spacing: 20) {
                        if hasError {
                            Text(setupManager.statusMessage)
                                .font(.callout)
                                .foregroundColor(statusColor)
                                .multilineTextAlignment(.center)
                                .frame(maxWidth: 550, minHeight: 60)
                                .padding(.horizontal, 20)
                                .padding(.vertical, 12)
                                .background(Color.red.opacity(0.1))
                                .cornerRadius(8)
                                .animation(.easeInOut(duration: 0.2), value: setupManager.statusMessage)
                        }
                        
                        Picker("Python version", selection: $setupManager.selectedPythonVersion) {
                            ForEach(setupManager.availableVersions, id: \.self) { version in
                                Text("Python \(version)\(setupManager.isEnvironmentReady(for: version) ? " — Ready" : setupManager.detectedPythons[version] != nil ? " — Installed" : "")\(!SetupManager.supportedVersions.contains(version) && !setupManager.isEnvironmentReady(for: version) ? " — Unsupported" : "")").tag(version)
                            }
                        }
                        .frame(width: 360)

                        if setupManager.isDetectingPython {
                            ProgressView("Detecting installed Python versions…").controlSize(.small)
                        } else if setupManager.isEnvironmentReady(for: setupManager.selectedPythonVersion) {
                            Text("Ready: \(setupManager.baseDir.appendingPathComponent(SetupManager.environmentName(for: setupManager.selectedPythonVersion)).appendingPathComponent("bin/python").path)")
                                .font(.caption).foregroundStyle(.secondary)
                                .textSelection(.enabled).lineLimit(2)
                        } else if let path = setupManager.detectedPythons[setupManager.selectedPythonVersion] {
                            Text("Detected: \(path)")
                                .font(.caption).foregroundStyle(.secondary)
                                .textSelection(.enabled).lineLimit(2)
                        }
                        if !SetupManager.supportedVersions.contains(setupManager.selectedPythonVersion) && !setupManager.isEnvironmentReady(for: setupManager.selectedPythonVersion) {
                            Text("Kokoro dependencies currently support Python 3.10–3.12.")
                                .font(.caption).foregroundStyle(.secondary)
                        }
                        Button("Refresh installed versions") { setupManager.refreshPythonInstallations() }
                            .disabled(setupManager.isDetectingPython)

                        Button(action: {
                            setupManager.runSetup()
                        }) {
                            Text(buttonText)
                                .font(.headline)
                                .frame(width: 220, height: 20)
                        }
                        .buttonStyle(.borderedProminent)
                        .controlSize(.large)
                        .disabled(setupManager.isDetectingPython || (!SetupManager.supportedVersions.contains(setupManager.selectedPythonVersion) && !setupManager.isEnvironmentReady(for: setupManager.selectedPythonVersion)))
                        if setupManager.canReturnToApp {
                            Button("Back to App") { setupManager.returnToApp() }
                        }
                    }
                }
            }
            .frame(minHeight: 140) // Prevents UI jumping when switching between button and progress
            
            Spacer()
        }
        .padding(60)
        .frame(minWidth: 900, minHeight: 700) // Matches MainView dimensions exactly to prevent shrinking
    }
}

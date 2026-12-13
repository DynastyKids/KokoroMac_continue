import SwiftUI
import UniformTypeIdentifiers

struct LeftPanel: View {
    @Binding var textInput: String
    @EnvironmentObject var ttsManager: TTSManager
    @EnvironmentObject var appSettings: AppSettings
     
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            
            // Speech Text Area (Takes remaining space)
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text("Speech Text")
                        .font(.headline)
                        .foregroundStyle(.primary)
                    Spacer()
                    Button(action: { textInput = "" }) {
                        Image(systemName: "trash")
                    }
                    .buttonStyle(.plain)
                    .foregroundColor(.secondary)
                }
                
                ZStack(alignment: .bottomTrailing) {
                    RoundedRectangle(cornerRadius: 10)
                        .fill(.regularMaterial)
                    
                    MacTextEditor(text: $textInput, insertSignal: appSettings.insertDirective, theme: appSettings.appTheme, appSettings: appSettings)
                        .padding(12)
                        .padding(.bottom, 20)
                     
                    Text("\(textInput.count) characters")
                        .font(.caption)
                        .foregroundStyle(.tertiary)
                        .monospacedDigit()
                        .padding(.trailing, 16)
                        .padding(.bottom, 8)
                }
            }
            .frame(maxHeight: .infinity)
            

        }
        .padding(20)
    }
}


struct AudioPreviewSection: View {
    @Binding var firstVoice: Voice
    @Binding var secondVoice: Voice?
    @Binding var firstSpeed: Double
    @Binding var secondSpeed: Double
    @EnvironmentObject var ttsManager: TTSManager

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Audio Preview").font(.headline)
            HStack(spacing: 12) {
                AudioPreviewCard(number: 1, voice: Binding(
                    get: { firstVoice },
                    set: { if let voice = $0 { firstVoice = voice } }
                ), speed: $firstSpeed, allowsNone: false, audio: ttsManager.firstAudio)
                AudioPreviewCard(number: 2, voice: $secondVoice, speed: $secondSpeed, allowsNone: true,
                                 audio: ttsManager.secondAudio)
            }
        }
        .onChange(of: firstVoice) { _, _ in ttsManager.firstAudio = nil }
        .onChange(of: secondVoice) { _, _ in ttsManager.secondAudio = nil }
        .padding(.horizontal, 20)
        .padding(.bottom, 20)
    }
}

struct AudioPreviewCard: View {
    let number: Int
    @Binding var voice: Voice?
    @Binding var speed: Double
    let allowsNone: Bool
    let audio: GeneratedAudio?
    @EnvironmentObject var ttsManager: TTSManager
    @EnvironmentObject var appSettings: AppSettings
    @State private var showVoicePicker = false
    @State private var downloadMessage: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text("Player \(number)").font(.caption.weight(.medium)).foregroundStyle(.secondary)
                Spacer()
                Button { if let audio { download(audio) } } label: {
                    Label("Download", systemImage: "arrow.down.to.line")
                }
                .buttonStyle(.plain)
                .font(.caption)
                .disabled(audio == nil)
                .help("Download Player \(number) audio")
            }
            Button { showVoicePicker.toggle() } label: {
                HStack(spacing: 8) {
                    Image(systemName: "person.wave.2.fill").foregroundStyle(appSettings.appTheme.accentColor)
                    Text(voice?.name ?? "None").lineLimit(1)
                    if let voice {
                        Text(voice.languageName).font(.caption).foregroundStyle(.secondary).lineLimit(1)
                    }
                    Spacer(minLength: 0)
                    Image(systemName: "chevron.up.chevron.down").foregroundStyle(.secondary)
                }
                .padding(.horizontal, 8).padding(.vertical, 6)
                .contentShape(Rectangle())
                .background(.quaternary.opacity(0.5), in: RoundedRectangle(cornerRadius: 7))
            }
            .buttonStyle(.plain)
            .disabled(ttsManager.isGenerating)
            .popover(isPresented: $showVoicePicker, arrowEdge: .top) {
                VoicePickerPopover(selectedVoice: $voice, allowsNone: allowsNone)
            }
            if let audio {
                AudioPlayerView(audioURL: audio.url, autoplay: number == 1)
                    .id(audio.url)
            } else {
                VStack(spacing: 6) {
                    Image(systemName: "waveform").font(.system(size: 20, weight: .light))
                    Text(voice == nil ? "No voice selected" : "Generated audio will appear here").font(.caption)
                }
                .foregroundStyle(.secondary)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
            HStack(spacing: 8) {
                Text("Speech Speed").font(.caption).foregroundStyle(.secondary)
                Slider(value: $speed, in: 0.5...1.5, step: 0.1)
                    .tint(appSettings.appTheme.accentColor)
                    .disabled(ttsManager.isGenerating || voice == nil)
                    .accessibilityLabel("Player \(number) generation speed")
                    .help("Applies to the next generated audio")
                Text(String(format: "%.1fx", speed)).font(.caption.monospacedDigit()).frame(width: 34)
            }
            if let downloadMessage {
                Text(downloadMessage).font(.caption2).foregroundStyle(.secondary).lineLimit(1)
            }
        }
        .padding(12)
        .frame(maxWidth: .infinity, minHeight: 198, maxHeight: 198)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 10))
        .onChange(of: audio?.url) { _, _ in downloadMessage = nil }
    }

    private func download(_ audio: GeneratedAudio) {
        do {
            guard let directory = FileManager.default.urls(for: .downloadsDirectory, in: .userDomainMask).first else {
                throw CocoaError(.fileNoSuchFile)
            }
            let destination = try audio.save(to: directory, player: number)
            downloadMessage = "Saved to Downloads: \(destination.lastPathComponent)"
        } catch {
            downloadMessage = nil
            ttsManager.errorMessage = "Download failed: \(error.localizedDescription)"
        }
    }
}

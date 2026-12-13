import SwiftUI
import UniformTypeIdentifiers
import Combine

struct ToolboxRow: View {
    let icon: String; let title: String; let theme: AppTheme; let action: () -> Void
    var body: some View {
        Button(action: action) {
            HStack {
                Image(systemName: icon).foregroundColor(theme.isTrueDark ? .white : .primary).frame(width: 20)
                Text(title).foregroundColor(theme.isTrueDark ? .white : .primary)
                Spacer()
            }
            .padding(.vertical, 10).contentShape(Rectangle())
        }.buttonStyle(.plain)
    }
}

struct RightPanel: View {
    @Binding var textInput: String
    @Binding var selectedVoice: Voice
    @Binding var secondVoice: Voice?
    @Binding var firstSpeed: Double
    @Binding var secondSpeed: Double
    @EnvironmentObject var ttsManager: TTSManager
    @EnvironmentObject var appSettings: AppSettings
    
    @State private var showPhonemeHelp = false
    
    var primaryText: Color { appSettings.appTheme.isTrueDark ? .white : .primary }
    var secondaryText: Color { appSettings.appTheme.isTrueDark ? Color(red: 0.55, green: 0.55, blue: 0.58) : .secondary }
    var borderColor: Color { appSettings.appTheme.isTrueDark ? Color(red: 0.15, green: 0.15, blue: 0.15) : .white.opacity(0.1) }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            
            // 2. Speech Toolbox Card
            VStack(alignment: .leading, spacing: 0) {
                Text("Speech Toolbox").font(.headline).foregroundColor(primaryText).padding(.bottom, 4)
                
                ToolboxRow(icon: "pause.rectangle", title: "Short Pause (0.5s)", theme: appSettings.appTheme) {
                    appSettings.insertDirective.send("[breaktime=0.5s]")
                }
                Divider().background(borderColor)
                ToolboxRow(icon: "pause.rectangle", title: "Medium Pause (1.0s)", theme: appSettings.appTheme) {
                    appSettings.insertDirective.send("[breaktime=1.0s]")
                }
                Divider().background(borderColor)
                ToolboxRow(icon: "pause.rectangle", title: "Long Pause (2.0s)", theme: appSettings.appTheme) {
                    appSettings.insertDirective.send("[breaktime=2.0s]")
                }
                Divider().background(borderColor)
                ToolboxRow(icon: "pause.rectangle", title: "Extra Long Pause (5.0s)", theme: appSettings.appTheme) {
                    appSettings.insertDirective.send("[breaktime=5.0s]")
                }
                Divider().background(borderColor)

                HStack(spacing: 0) {
                    ToolboxRow(icon: "character.phonetic", title: "Phoneme Override", theme: appSettings.appTheme) { appSettings.insertDirective.send("PHONEME_OVERRIDE") }
                    Button(action: { showPhonemeHelp.toggle() }) { Image(systemName: "questionmark.circle").foregroundColor(secondaryText).padding(.trailing, 4) }
                        .buttonStyle(.plain).popover(isPresented: $showPhonemeHelp, arrowEdge: .leading) { phonemeHelpView }
                }
            }
            .padding(12)
            .background(RoundedRectangle(cornerRadius: 12).fill(appSettings.appTheme.isTrueDark ? Color(red: 0.10, green: 0.10, blue: 0.10) : .clear))
            .background { if !appSettings.appTheme.isTrueDark { RoundedRectangle(cornerRadius: 12).fill(.ultraThinMaterial) } }
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(borderColor, lineWidth: 1))

            Menu {
                Button("The Big Bang Theory") {
                    loadSample(
                        text: "The Big Bang theory posits that the universe began as an extremely hot and dense point approximately 13.8 billion years ago. This singularity expanded rapidly, leading to the formation of matter, galaxies, and cosmic structures. Observations of cosmic microwave background radiation provide strong evidence supporting this model.",
                        firstVoiceID: "af_heart", secondVoiceID: "am_michael")
                }
                Button("Paraphrasing") {
                    loadSample(
                        text: "Paraphrasing is often defined as putting a passage from an author into your own words. However, what are your own words? How different must your paraphrase be from the original? The answer is it should be considerably different. The whole point of paraphrasing is to show you have read and understood another person’s ideas and can summarize them in your own writing style rather than borrowing their phrases.",
                        firstVoiceID: "bf_emma", secondVoiceID: "bm_george")
                }
                Button("William Shakespeare") {
                    loadSample(
                        text: "Three hundred and eighty years after his death, William Shakespeare remains the central author of the English-speaking world; he is the most quoted poet and the most regularly produced playwright — and now among the most popular screenwriters as well. Why is that, and who “is” he?",
                        firstVoiceID: "af_sarah", secondVoiceID: "bm_fable")
                }
            } label: {
                Label("Sample Text", systemImage: "text.book.closed")
                    .frame(maxWidth: .infinity)
            }
            .menuStyle(.borderedButton)
            .controlSize(.large)
            .disabled(ttsManager.isGenerating)

            Spacer()
            
            if let error = ttsManager.errorMessage {
                Label(error, systemImage: "exclamationmark.triangle.fill")
                    .font(.caption)
                    .foregroundColor(.red)
                    .fixedSize(horizontal: false, vertical: true)
            }
            
            // 4. Bottom Action Buttons
            Button {
                // Use ttsReadyText. Fallback to textInput just in case it hasn't populated yet.
                let textToGenerate = appSettings.ttsReadyText.isEmpty ? textInput : appSettings.ttsReadyText
                ttsManager.generateSpeech(text: textToGenerate, voice: selectedVoice, secondVoice: secondVoice, firstSpeed: firstSpeed, secondSpeed: secondSpeed)
            } label: {
                HStack {
                    if !ttsManager.isServerReady {
                        ProgressView().controlSize(.small).tint(.white)
                        Text("Starting Server...").fontWeight(.bold)
                    } else if ttsManager.isGenerating {
                        ProgressView().controlSize(.small).tint(.white)
                        Text("Generating...").fontWeight(.bold)
                    } else {
                        Image(systemName: "waveform.badge.mic")
                        Text("Generate Speech").fontWeight(.bold)
                    }
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 10)
            }
            .buttonStyle(.borderedProminent)
            .tint(appSettings.appTheme.accentColor)
            .controlSize(.large)
            .disabled(!ttsManager.isServerReady || ttsManager.isGenerating || textInput.isEmpty)
            

        }
        .padding(20)
    }
    
    private func loadSample(text: String, firstVoiceID: String, secondVoiceID: String) {
        guard let first = VoiceLibrary.availableVoices.first(where: { $0.id == firstVoiceID }),
              let second = VoiceLibrary.availableVoices.first(where: { $0.id == secondVoiceID }) else { return }
        textInput = text
        appSettings.ttsReadyText = text
        selectedVoice = first
        secondVoice = second
        ttsManager.firstAudio = nil
        ttsManager.secondAudio = nil
        ttsManager.errorMessage = nil
    }

    private var phonemeHelpView: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Phoneme Override").font(.headline)
            Text("Syntax: `[word](/ipa/)`").font(.system(.caption, design: .monospaced))
            Text("Example: `[Kokoro](/kˈOkəɹO/)`").font(.system(.caption, design: .monospaced))
        }.padding().frame(width: 250)
    }
    
}

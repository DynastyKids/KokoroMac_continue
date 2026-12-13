import SwiftUI
import AVFoundation
import Combine

class AudioPlayerViewModel: NSObject, ObservableObject, AVAudioPlayerDelegate {
    var audioPlayer: AVAudioPlayer?
    @Published var isPlaying = false
    @Published var waveformPoints: [CGFloat] = []
    
    func load(url: URL) {
        do {
            audioPlayer?.stop()
            audioPlayer = try AVAudioPlayer(contentsOf: url)
            audioPlayer?.delegate = self
            audioPlayer?.prepareToPlay()
            isPlaying = false
        } catch { print("Playback failed: \(error.localizedDescription)") }
    }

    func play(from time: TimeInterval? = nil) {
        guard let player = audioPlayer else { return }
        if let time = time { player.currentTime = time }
        else if player.currentTime >= player.duration { player.currentTime = 0 }
        isPlaying = player.play()
    }

    func pause() {
        audioPlayer?.pause()
        isPlaying = false
    }

    func stop() {
        audioPlayer?.stop()
        isPlaying = false
    }

    func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
        DispatchQueue.main.async { self.isPlaying = false }
    }
    
    func generateWaveform(from url: URL) {
        DispatchQueue.global(qos: .userInitiated).async {
            Thread.sleep(forTimeInterval: 0.2)
            guard FileManager.default.fileExists(atPath: url.path) else { return }
            do {
                let file = try AVAudioFile(forReading: url)
                let frameCount = AVAudioFrameCount(file.length)
                guard frameCount > 0, let buffer = AVAudioPCMBuffer(pcmFormat: file.processingFormat, frameCapacity: frameCount) else { return }
                try file.read(into: buffer)
                guard let channelData = buffer.floatChannelData?[0] else { return }
                let frameLength = Int(buffer.frameLength)
                let samplesCount = 80
                let samplesPerPoint = max(1, frameLength / samplesCount)
                var points: [CGFloat] = []
                for i in 0..<samplesCount {
                    let start = i * samplesPerPoint
                    let end = start + samplesPerPoint
                    var maxSample: Float = 0.0
                    for j in start..<end where j < frameLength { maxSample = max(maxSample, abs(channelData[j])) }
                    points.append(CGFloat(maxSample))
                }
                DispatchQueue.main.async { self.waveformPoints = points }
            } catch { print("❌ [Waveform] Error: \(error)") }
        }
    }
}

struct AudioPlayerView: View {
    let audioURL: URL
    var autoplay = false
    @StateObject private var viewModel = AudioPlayerViewModel()
    @EnvironmentObject var appSettings: AppSettings
    
    @State private var hoverLocation: CGPoint? = nil
    @State private var hoverTime: TimeInterval? = nil
    @State private var lastHoverTime: TimeInterval = 0

    var body: some View {
        VStack(spacing: 4) {
        HStack(spacing: 12) {
            Button(action: {
                if viewModel.isPlaying { viewModel.pause() } else { viewModel.play() }
            }) {
                Image(systemName: viewModel.isPlaying ? "pause.circle.fill" : "play.circle.fill")
                    .resizable().scaledToFit()
                    .frame(width: 32, height: 32)
                    .foregroundColor(appSettings.appTheme.accentColor)
            }
            .buttonStyle(.plain)
            
            TimelineView(.animation) { context in
                let duration = viewModel.audioPlayer?.duration ?? 1.0
                let currentTime = viewModel.audioPlayer?.currentTime ?? 0.0
                let progress = duration > 0 ? CGFloat(currentTime / duration) : 0
                let playedIndex = Int(progress * CGFloat(viewModel.waveformPoints.count))
                
                GeometryReader { geometry in
                    ZStack(alignment: .topLeading) {
                        HStack(alignment: .center, spacing: min(3, geometry.size.width / (CGFloat(max(1, viewModel.waveformPoints.count)) * 3))) {
                            if viewModel.waveformPoints.isEmpty {
                                Text("Processing...").foregroundStyle(.tertiary).font(.caption)
                            } else {
                                let count = CGFloat(viewModel.waveformPoints.count)
                                let spacing = min(3, geometry.size.width / (count * 3))
                                let totalSpacing = spacing * max(0, count - 1)
                                let barWidth = max(0.5, (geometry.size.width - totalSpacing) / count)
                                
                                ForEach(0..<viewModel.waveformPoints.count, id: \.self) { index in
                                    let normalized = viewModel.waveformPoints[index]
                                    let barHeight = max(4, geometry.size.height * normalized) // Restored 4px min height
                                    
                                    let isPlayed = index <= playedIndex
                                    let color = isPlayed ? appSettings.appTheme.accentColor : Color.primary.opacity(0.25)
                                    
                                    RoundedRectangle(cornerRadius: 2)
                                        .fill(color)
                                        .frame(width: barWidth, height: barHeight)
                                }
                            }
                        }
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
                        
                        if let loc = hoverLocation {
                            Rectangle().fill(appSettings.appTheme.accentColor.opacity(0.8)).frame(width: 1.5, height: geometry.size.height).offset(x: loc.x - 0.75).allowsHitTesting(false)
                        }
                        if let time = hoverTime, let loc = hoverLocation {
                            Text(String(format: "%02d:%02d.%01d", Int(time) / 60, Int(time) % 60, Int((time * 10).truncatingRemainder(dividingBy: 10))))
                                .font(.caption2.monospacedDigit()).padding(.horizontal, 6).padding(.vertical, 3)
                                .background(.regularMaterial).cornerRadius(4).shadow(radius: 2)
                                .offset(x: min(max(loc.x - 25, 0), geometry.size.width - 50), y: -25).allowsHitTesting(false)
                        }
                    }
                    .contentShape(Rectangle())
                    .onContinuousHover { phase in
                        switch phase {
                        case .active(let location):
                            hoverLocation = location
                            let duration = viewModel.audioPlayer?.duration ?? 0
                            if duration > 0 { hoverTime = duration * max(0, min(1, location.x / geometry.size.width)); lastHoverTime = hoverTime! }
                        case .ended: hoverLocation = nil; hoverTime = nil
                        }
                    }
                    .onTapGesture { location in
                        let duration = viewModel.audioPlayer?.duration ?? 0
                        if duration > 0 { viewModel.play(from: duration * max(0, min(1, location.x / geometry.size.width))) }
                    }
                }
            }
            .frame(height: 40)
        }
        }
        .onAppear {
            viewModel.load(url: audioURL)
            viewModel.generateWaveform(from: audioURL)
            if autoplay { viewModel.play() }
        }
        .onDisappear { viewModel.stop() }
    }
}

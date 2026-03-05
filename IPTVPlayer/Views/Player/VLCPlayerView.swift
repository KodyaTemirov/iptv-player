import SwiftUI
import AppKit
import VLCKitSPM

// MARK: - VLC Player View for HEVC/4K support

class VLCPlayerNSView: NSView {
    let mediaPlayer = VLCMediaPlayer()
    private var currentURL: URL?

    override init(frame: CGRect) {
        super.init(frame: frame)
        setup()
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        setup()
    }

    private func setup() {
        wantsLayer = true
        layer?.backgroundColor = NSColor.black.cgColor
        mediaPlayer.drawable = self
    }

    func play(url: URL) {
        // Avoid replaying same URL
        if currentURL == url && mediaPlayer.isPlaying {
            return
        }

        currentURL = url
        let media = VLCMedia(url: url)
        media.addOptions([
            "network-caching": 3000,
            "live-caching": 3000,
            "clock-jitter": 0,
            "clock-synchro": 0
        ])
        mediaPlayer.media = media
        mediaPlayer.play()
    }

    func stop() {
        mediaPlayer.stop()
        currentURL = nil
    }

    func pause() {
        mediaPlayer.pause()
    }

    func resume() {
        mediaPlayer.play()
    }

    var isPlaying: Bool {
        return mediaPlayer.isPlaying
    }

    var currentTime: Int32 {
        return mediaPlayer.time.intValue
    }

    func seek(to time: Int32) {
        mediaPlayer.time = VLCTime(int: time)
    }
}

struct VLCPlayerViewRepresentable: NSViewRepresentable {
    let url: URL?
    @Binding var isPlaying: Bool
    var onPlayerReady: ((VLCMediaPlayer) -> Void)?
    var onReady: (() -> Void)?
    var onError: ((String) -> Void)?

    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }

    func makeNSView(context: Context) -> VLCPlayerNSView {
        let view = VLCPlayerNSView()
        context.coordinator.playerView = view

        // Add delegate
        view.mediaPlayer.delegate = context.coordinator

        // Notify about player reference
        onPlayerReady?(view.mediaPlayer)

        return view
    }

    func updateNSView(_ nsView: VLCPlayerNSView, context: Context) {
        // Play new URL if changed
        if let url = url, context.coordinator.currentURL != url {
            context.coordinator.currentURL = url
            nsView.play(url: url)
        }

        // Handle play/pause state
        if url != nil {
            if !isPlaying && nsView.isPlaying {
                nsView.pause()
            } else if isPlaying && !nsView.isPlaying && nsView.mediaPlayer.media != nil {
                nsView.resume()
            }
        }
    }

    static func dismantleNSView(_ nsView: VLCPlayerNSView, coordinator: Coordinator) {
        nsView.stop()
    }

    class Coordinator: NSObject, VLCMediaPlayerDelegate {
        var parent: VLCPlayerViewRepresentable
        weak var playerView: VLCPlayerNSView?
        var currentURL: URL?

        init(_ parent: VLCPlayerViewRepresentable) {
            self.parent = parent
        }

        func mediaPlayerStateChanged(_ notification: Notification) {
            guard let player = playerView?.mediaPlayer else { return }

            DispatchQueue.main.async {
                switch player.state {
                case .playing:
                    self.parent.isPlaying = true
                    self.parent.onReady?()
                case .paused:
                    self.parent.isPlaying = false
                case .stopped:
                    self.parent.isPlaying = false
                case .error:
                    self.parent.isPlaying = false
                    self.parent.onError?("Ошибка воспроизведения")
                default:
                    break
                }
            }
        }
    }
}

import Foundation
import AVKit
import Combine

enum PlaybackSpeed: Float, CaseIterable {
    case slow = 0.5
    case normal = 1.0
    case fast = 1.5
    case faster = 2.0

    var displayName: String {
        switch self {
        case .slow: return "0.5x"
        case .normal: return "1x"
        case .fast: return "1.5x"
        case .faster: return "2x"
        }
    }
}

@MainActor
class PlayerViewModel: ObservableObject {
    @Published var player: AVPlayer?  // Kept for compatibility, not used with VLC
    @Published var currentChannel: Channel?
    @Published var isPlaying = false
    @Published var errorMessage: String?
    @Published var playbackSpeed: PlaybackSpeed = .normal

    private let persistenceService: PersistenceService

    init(persistenceService: PersistenceService) {
        self.persistenceService = persistenceService
    }

    func play(channel: Channel) {
        // Save position of current channel
        if currentChannel != nil {
            saveCurrentPosition()
        }

        currentChannel = channel
        errorMessage = nil
        isPlaying = false

        // Save to recent channels
        persistenceService.addRecentChannel(channel.id)

        // VLC player will be started automatically via VLCPlayerViewRepresentable
        // when currentChannel changes
    }

    func pause() {
        isPlaying = false
    }

    func resume() {
        isPlaying = true
    }

    func setSpeed(_ speed: PlaybackSpeed) {
        playbackSpeed = speed
    }

    func togglePlayPause() {
        if isPlaying {
            pause()
        } else {
            resume()
        }
    }

    func stop() {
        saveCurrentPosition()
        currentChannel = nil
        isPlaying = false
    }

    func saveCurrentPosition() {
        // Position saving is handled by VLC player view
        // This is a placeholder for compatibility
    }

    func cleanup() {
        stop()
    }
}

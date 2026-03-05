import Foundation
import Combine
import VLCKitSPM

@MainActor
class VLCPlayerViewModel: ObservableObject {
    @Published var currentChannel: Channel?
    @Published var isPlaying = false
    @Published var errorMessage: String?
    @Published var currentURL: URL?

    private let persistenceService: PersistenceService
    private var vlcPlayer: VLCMediaPlayer?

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
        currentURL = channel.streamURL

        // Save to recent channels
        persistenceService.addRecentChannel(channel.id)
    }

    func setVLCPlayer(_ player: VLCMediaPlayer?) {
        self.vlcPlayer = player
    }

    func pause() {
        vlcPlayer?.pause()
        isPlaying = false
    }

    func resume() {
        vlcPlayer?.play()
        isPlaying = true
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
        vlcPlayer?.stop()
        currentURL = nil
        isPlaying = false
    }

    func saveCurrentPosition() {
        guard let channel = currentChannel,
              let player = vlcPlayer else { return }

        let currentTime = Double(player.time.intValue) / 1000.0
        if currentTime.isFinite && currentTime > 0 {
            persistenceService.savePlaybackPosition(channelId: channel.id, position: currentTime)
        }
    }

    func cleanup() {
        stop()
    }
}

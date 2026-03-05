import Foundation

class PersistenceService {
    private let defaults = UserDefaults.standard

    private enum Keys {
        static let favorites = "favorites"
        static let playlistHistory = "playlistHistory"
        static let playbackPositions = "playbackPositions"
        static let lastPlaylistURL = "lastPlaylistURL"
        static let recentChannels = "recentChannels"
    }

    // MARK: - Favorites

    func saveFavorites(_ ids: Set<UUID>) {
        let strings = ids.map { $0.uuidString }
        defaults.set(strings, forKey: Keys.favorites)
    }

    func loadFavorites() -> Set<UUID> {
        guard let strings = defaults.stringArray(forKey: Keys.favorites) else {
            return []
        }
        return Set(strings.compactMap { UUID(uuidString: $0) })
    }

    // MARK: - Playlist History

    func savePlaylistHistory(_ items: [PlaylistHistoryItem]) {
        let encoder = JSONEncoder()
        if let data = try? encoder.encode(items) {
            defaults.set(data, forKey: Keys.playlistHistory)
        }
    }

    func loadPlaylistHistory() -> [PlaylistHistoryItem] {
        guard let data = defaults.data(forKey: Keys.playlistHistory) else {
            return []
        }
        let decoder = JSONDecoder()
        return (try? decoder.decode([PlaylistHistoryItem].self, from: data)) ?? []
    }

    func addToHistory(_ item: PlaylistHistoryItem) {
        var history = loadPlaylistHistory()
        history.removeAll { $0.url == item.url }
        history.insert(item, at: 0)
        if history.count > 10 {
            history = Array(history.prefix(10))
        }
        savePlaylistHistory(history)
    }

    func clearPlaylistHistory() {
        defaults.removeObject(forKey: Keys.playlistHistory)
    }

    // MARK: - Playback Positions

    func savePlaybackPosition(channelId: UUID, position: TimeInterval) {
        var positions = loadAllPlaybackPositions()
        positions[channelId.uuidString] = position
        defaults.set(positions, forKey: Keys.playbackPositions)
    }

    func loadPlaybackPosition(channelId: UUID) -> TimeInterval? {
        let positions = loadAllPlaybackPositions()
        return positions[channelId.uuidString]
    }

    private func loadAllPlaybackPositions() -> [String: TimeInterval] {
        return defaults.dictionary(forKey: Keys.playbackPositions) as? [String: TimeInterval] ?? [:]
    }

    // MARK: - Last Playlist

    func saveLastPlaylistURL(_ url: URL) {
        defaults.set(url.absoluteString, forKey: Keys.lastPlaylistURL)
    }

    func loadLastPlaylistURL() -> URL? {
        guard let urlString = defaults.string(forKey: Keys.lastPlaylistURL) else {
            return nil
        }
        return URL(string: urlString)
    }

    // MARK: - Recent Channels

    func addRecentChannel(_ channelId: UUID) {
        var recentIds = loadRecentChannelIds()
        recentIds.removeAll { $0 == channelId }
        recentIds.insert(channelId, at: 0)
        if recentIds.count > 20 {
            recentIds = Array(recentIds.prefix(20))
        }
        let strings = recentIds.map { $0.uuidString }
        defaults.set(strings, forKey: Keys.recentChannels)
    }

    func loadRecentChannelIds() -> [UUID] {
        guard let strings = defaults.stringArray(forKey: Keys.recentChannels) else {
            return []
        }
        return strings.compactMap { UUID(uuidString: $0) }
    }

    func getRecentChannels(from channels: [Channel]) -> [Channel] {
        let recentIds = loadRecentChannelIds()
        let channelDict = Dictionary(uniqueKeysWithValues: channels.map { ($0.id, $0) })
        return recentIds.compactMap { channelDict[$0] }
    }
}

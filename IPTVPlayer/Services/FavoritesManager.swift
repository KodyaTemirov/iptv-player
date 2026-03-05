import Foundation
import Combine

@MainActor
class FavoritesManager: ObservableObject {
    @Published private(set) var favoriteIds: Set<UUID> = []

    private let persistenceService: PersistenceService

    init(persistenceService: PersistenceService) {
        self.persistenceService = persistenceService
        self.favoriteIds = persistenceService.loadFavorites()
    }

    func addFavorite(_ channel: Channel) {
        favoriteIds.insert(channel.id)
        persistenceService.saveFavorites(favoriteIds)
    }

    func removeFavorite(_ channel: Channel) {
        favoriteIds.remove(channel.id)
        persistenceService.saveFavorites(favoriteIds)
    }

    func isFavorite(_ channel: Channel) -> Bool {
        favoriteIds.contains(channel.id)
    }

    func toggleFavorite(_ channel: Channel) {
        if isFavorite(channel) {
            removeFavorite(channel)
        } else {
            addFavorite(channel)
        }
    }

    func getFavoriteChannels(from channels: [Channel]) -> [Channel] {
        channels.filter { favoriteIds.contains($0.id) }
    }
}

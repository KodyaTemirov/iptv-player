import SwiftUI
import Combine

@MainActor
class AppState: ObservableObject {
    @Published var playlistViewModel: PlaylistViewModel
    @Published var playerViewModel: PlayerViewModel
    @Published var favoritesManager: FavoritesManager
    @Published var epgService: EPGService
    let persistenceService: PersistenceService

    private var cancellables = Set<AnyCancellable>()

    init() {
        self.persistenceService = PersistenceService()
        self.favoritesManager = FavoritesManager(persistenceService: persistenceService)
        self.playlistViewModel = PlaylistViewModel(persistenceService: persistenceService)
        self.playerViewModel = PlayerViewModel(persistenceService: persistenceService)
        self.epgService = EPGService()

        playlistViewModel.objectWillChange.sink { [weak self] _ in
            self?.objectWillChange.send()
        }.store(in: &cancellables)

        playerViewModel.objectWillChange.sink { [weak self] _ in
            self?.objectWillChange.send()
        }.store(in: &cancellables)

        favoritesManager.objectWillChange.sink { [weak self] _ in
            self?.objectWillChange.send()
        }.store(in: &cancellables)

        epgService.objectWillChange.sink { [weak self] _ in
            self?.objectWillChange.send()
        }.store(in: &cancellables)
    }
}

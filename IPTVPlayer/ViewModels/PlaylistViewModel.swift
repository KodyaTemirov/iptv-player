import Foundation
import Combine

@MainActor
class PlaylistViewModel: ObservableObject {
    @Published var currentPlaylist: Playlist?
    @Published var isLoading = false
    @Published var errorMessage: String?
    @Published var playlistHistory: [PlaylistHistoryItem] = []
    @Published var urlInput: String = ""
    @Published var epgURL: URL?

    private let networkService: NetworkServiceProtocol
    private let parser: M3UParser
    private let persistenceService: PersistenceService
    private var loadTask: Task<Void, Never>?

    init(
        networkService: NetworkServiceProtocol = NetworkService(),
        parser: M3UParser = M3UParser(),
        persistenceService: PersistenceService
    ) {
        self.networkService = networkService
        self.parser = parser
        self.persistenceService = persistenceService
        self.playlistHistory = persistenceService.loadPlaylistHistory()

        if let lastURL = persistenceService.loadLastPlaylistURL() {
            self.urlInput = lastURL.absoluteString
        }
    }

    func loadPlaylist() async {
        let trimmedInput = urlInput.trimmingCharacters(in: .whitespaces)

        guard !trimmedInput.isEmpty else {
            errorMessage = "Введите URL плейлиста"
            return
        }

        guard NetworkService.validateURL(trimmedInput) else {
            errorMessage = "Неверный формат URL. URL должен начинаться с http:// или https://"
            return
        }

        guard let url = URL(string: trimmedInput) else {
            errorMessage = "Неверный формат URL"
            return
        }

        await loadPlaylist(from: url)
    }

    func loadPlaylist(from url: URL) async {
        // Cancel previous task if exists
        loadTask?.cancel()

        isLoading = true
        errorMessage = nil

        loadTask = Task {
            do {
                try Task.checkCancellation()
                let content = try await networkService.fetchPlaylist(from: url)

                try Task.checkCancellation()
                let parseResult = try parser.parseWithEPG(content: content)

                let playlist = Playlist(
                    sourceURL: url,
                    channels: parseResult.channels
                )

                self.currentPlaylist = playlist
                self.epgURL = parseResult.epgURL
                self.persistenceService.saveLastPlaylistURL(url)

                let historyItem = PlaylistHistoryItem(
                    url: url,
                    name: url.lastPathComponent,
                    channelCount: parseResult.channels.count
                )
                self.persistenceService.addToHistory(historyItem)
                self.playlistHistory = self.persistenceService.loadPlaylistHistory()

            } catch is CancellationError {
                self.errorMessage = "Загрузка отменена"
            } catch {
                self.errorMessage = error.localizedDescription
            }

            self.isLoading = false
        }

        await loadTask?.value
    }

    func cancelLoading() {
        loadTask?.cancel()
        loadTask = nil
        isLoading = false
        errorMessage = nil
    }

    func loadFromHistory(_ item: PlaylistHistoryItem) async {
        urlInput = item.url.absoluteString
        await loadPlaylist(from: item.url)
    }

    func loadPlaylistFromFile(_ fileURL: URL) async {
        loadTask?.cancel()

        isLoading = true
        errorMessage = nil

        loadTask = Task {
            do {
                try Task.checkCancellation()

                // Read file content with security scope
                let gotAccess = fileURL.startAccessingSecurityScopedResource()
                defer {
                    if gotAccess {
                        fileURL.stopAccessingSecurityScopedResource()
                    }
                }

                let content = try String(contentsOf: fileURL, encoding: .utf8)

                try Task.checkCancellation()
                let parseResult = try parser.parseWithEPG(content: content)

                let playlist = Playlist(
                    sourceURL: fileURL,
                    channels: parseResult.channels
                )

                self.currentPlaylist = playlist
                self.epgURL = parseResult.epgURL
                self.urlInput = fileURL.path

                // Add to history with file:// URL
                let historyItem = PlaylistHistoryItem(
                    url: fileURL,
                    name: fileURL.lastPathComponent,
                    channelCount: parseResult.channels.count
                )
                self.persistenceService.addToHistory(historyItem)
                self.playlistHistory = self.persistenceService.loadPlaylistHistory()

            } catch is CancellationError {
                self.errorMessage = "Загрузка отменена"
            } catch {
                self.errorMessage = "Ошибка чтения файла: \(error.localizedDescription)"
            }

            self.isLoading = false
        }

        await loadTask?.value
    }

    func clearPlaylist() {
        currentPlaylist = nil
        errorMessage = nil
    }

    func clearError() {
        errorMessage = nil
    }

    func clearHistory() {
        persistenceService.clearPlaylistHistory()
        playlistHistory = []
    }
}

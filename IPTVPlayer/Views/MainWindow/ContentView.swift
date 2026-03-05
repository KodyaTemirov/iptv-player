import SwiftUI
import AVKit
import UniformTypeIdentifiers
import AppKit

struct ContentView: View {
    @EnvironmentObject private var appState: AppState

    @State private var selectedSection: SidebarSection = .all
    @State private var searchText: String = ""
    @State private var showingPlaylistSheet = false
    @State private var selectedChannelIndex: Int = 0
    @State private var isDraggingOver = false
    @State private var isFullscreen = false

    private var playlist: Playlist? {
        appState.playlistViewModel.currentPlaylist
    }

    private var currentChannels: [Channel] {
        guard let playlist = playlist else { return [] }
        return filteredChannels(from: playlist)
    }

    private var groups: [ChannelGroup] {
        playlist?.groups ?? []
    }

    @State private var showChannelList = true

    var body: some View {
        Group {
            if isFullscreen {
                // Fullscreen: player + right sidebar for channels
                HStack(spacing: 0) {
                    // Video player
                    VideoPlayerView(
                        viewModel: appState.playerViewModel,
                        epgService: appState.epgService,
                        channels: currentChannels,
                        groups: groups,
                        favoritesCount: appState.favoritesManager.favoriteIds.count,
                        selectedSection: selectedSection,
                        showChannelListButton: true,
                        isChannelListVisible: showChannelList,
                        onChannelSelect: { channel in
                            appState.playerViewModel.play(channel: channel)
                        },
                        onSectionSelect: { section in
                            selectedSection = section
                        },
                        onToggleChannelList: {
                            withAnimation(.easeInOut(duration: 0.25)) {
                                showChannelList.toggle()
                            }
                        }
                    )

                    // Right sidebar with channels (fullscreen)
                    if showChannelList {
                        FullscreenRightSidebar(
                            channels: currentChannels,
                            groups: groups,
                            favoritesCount: appState.favoritesManager.favoriteIds.count,
                            selectedSection: selectedSection,
                            currentChannel: appState.playerViewModel.currentChannel,
                            onChannelSelect: { channel in
                                appState.playerViewModel.play(channel: channel)
                            },
                            onSectionSelect: { section in
                                selectedSection = section
                            },
                            onClose: {
                                withAnimation(.easeInOut(duration: 0.25)) {
                                    showChannelList = false
                                }
                            }
                        )
                        .frame(width: 320)
                        .transition(.move(edge: .trailing).combined(with: .opacity))
                    }
                }
            } else {
                // Normal mode: categories left, player center, channels right
                HStack(spacing: 0) {
                    // Left sidebar with categories
                    NavigationSidebar(
                        selectedSection: $selectedSection,
                        playlistViewModel: appState.playlistViewModel,
                        favoritesManager: appState.favoritesManager,
                        showPlaylistSheet: $showingPlaylistSheet
                    )
                    .frame(width: 220)

                    Divider()

                    // Video player
                    VideoPlayerView(
                        viewModel: appState.playerViewModel,
                        epgService: appState.epgService,
                        channels: currentChannels,
                        groups: groups,
                        favoritesCount: appState.favoritesManager.favoriteIds.count,
                        selectedSection: selectedSection,
                        showChannelListButton: false,
                        isChannelListVisible: true,
                        onChannelSelect: { channel in
                            appState.playerViewModel.play(channel: channel)
                        },
                        onSectionSelect: { section in
                            selectedSection = section
                        },
                        onToggleChannelList: nil
                    )

                    Divider()

                    // Right sidebar with channels
                    channelListSection
                        .frame(width: 300)
                }
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: NSWindow.willEnterFullScreenNotification)) { _ in
            isFullscreen = true
        }
        .onReceive(NotificationCenter.default.publisher(for: NSWindow.willExitFullScreenNotification)) { _ in
            isFullscreen = false
        }
        .sheet(isPresented: $showingPlaylistSheet) {
            PlaylistSheetView(viewModel: appState.playlistViewModel, isPresented: $showingPlaylistSheet)
        }
        .onAppear {
            if playlist == nil {
                showingPlaylistSheet = true
            }
        }
        .onChange(of: appState.playlistViewModel.epgURL) { epgURL in
            // Auto-load EPG when playlist contains EPG URL
            if let epgURL = epgURL {
                Task {
                    await appState.epgService.loadEPG(from: epgURL)
                }
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: .focusSearch)) { _ in
            NotificationCenter.default.post(name: .doFocusSearch, object: nil)
        }
        .onReceive(NotificationCenter.default.publisher(for: .showPlaylistSheet)) { _ in
            showingPlaylistSheet = true
        }
        .onReceive(NotificationCenter.default.publisher(for: .nextChannel)) { _ in
            navigateChannel(direction: 1)
        }
        .onReceive(NotificationCenter.default.publisher(for: .previousChannel)) { _ in
            navigateChannel(direction: -1)
        }
        .onDrop(of: [.url, .text, .fileURL], isTargeted: $isDraggingOver) { providers in
            handleDrop(providers: providers)
        }
        .overlay {
            if isDraggingOver {
                ZStack {
                    Color.black.opacity(0.5)
                    VStack(spacing: 16) {
                        Image(systemName: "arrow.down.doc")
                            .font(.system(size: 48))
                            .foregroundColor(.white)
                        Text("Перетащите плейлист")
                            .font(.headline)
                            .foregroundColor(.white)
                        Text("URL или M3U файл")
                            .font(.subheadline)
                            .foregroundColor(.white.opacity(0.8))
                    }
                    .padding(40)
                    .background(Color.accentColor.opacity(0.8))
                    .cornerRadius(20)
                }
            }
        }
    }

    private func handleDrop(providers: [NSItemProvider]) -> Bool {
        for provider in providers {
            // Handle file URLs (local M3U files)
            if provider.hasItemConformingToTypeIdentifier(UTType.fileURL.identifier) {
                provider.loadItem(forTypeIdentifier: UTType.fileURL.identifier, options: nil) { item, _ in
                    if let data = item as? Data,
                       let path = String(data: data, encoding: .utf8),
                       let fileURL = URL(string: path) {
                        let ext = fileURL.pathExtension.lowercased()
                        if ext == "m3u" || ext == "m3u8" {
                            Task { @MainActor in
                                await appState.playlistViewModel.loadPlaylistFromFile(fileURL)
                            }
                        }
                    }
                }
                return true
            }

            // Handle regular URLs
            if provider.canLoadObject(ofClass: URL.self) {
                _ = provider.loadObject(ofClass: URL.self) { url, _ in
                    if let url = url {
                        // Check if it's a local file
                        if url.isFileURL {
                            let ext = url.pathExtension.lowercased()
                            if ext == "m3u" || ext == "m3u8" {
                                Task { @MainActor in
                                    await appState.playlistViewModel.loadPlaylistFromFile(url)
                                }
                            }
                        } else {
                            Task { @MainActor in
                                appState.playlistViewModel.urlInput = url.absoluteString
                                await appState.playlistViewModel.loadPlaylist()
                            }
                        }
                    }
                }
                return true
            }

            // Handle text (URL strings)
            if provider.hasItemConformingToTypeIdentifier(UTType.text.identifier) {
                provider.loadItem(forTypeIdentifier: UTType.text.identifier, options: nil) { item, _ in
                    if let data = item as? Data,
                       let urlString = String(data: data, encoding: .utf8),
                       NetworkService.validateURL(urlString) {
                        Task { @MainActor in
                            appState.playlistViewModel.urlInput = urlString
                            await appState.playlistViewModel.loadPlaylist()
                        }
                    } else if let urlString = item as? String,
                              NetworkService.validateURL(urlString) {
                        Task { @MainActor in
                            appState.playlistViewModel.urlInput = urlString
                            await appState.playlistViewModel.loadPlaylist()
                        }
                    }
                }
                return true
            }
        }
        return false
    }

    private func navigateChannel(direction: Int) {
        let channels = currentChannels
        guard !channels.isEmpty else { return }

        if let currentChannel = appState.playerViewModel.currentChannel,
           let currentIndex = channels.firstIndex(where: { $0.id == currentChannel.id }) {
            let newIndex = (currentIndex + direction + channels.count) % channels.count
            appState.playerViewModel.play(channel: channels[newIndex])
        } else if let firstChannel = channels.first {
            appState.playerViewModel.play(channel: firstChannel)
        }
    }

    private var sectionTitle: String {
        switch selectedSection {
        case .all:
            return "Все каналы"
        case .favorites:
            return "Избранное"
        case .recent:
            return "Недавние"
        case .group(let group):
            return group.name
        }
    }

    @ViewBuilder
    private var channelListSection: some View {
        if let playlist = playlist {
            ChannelListView(
                channels: filteredChannels(from: playlist),
                searchText: $searchText,
                playerViewModel: appState.playerViewModel,
                favoritesManager: appState.favoritesManager,
                epgService: appState.epgService,
                title: sectionTitle
            )
        } else if appState.playlistViewModel.isLoading {
            VStack {
                ProgressView()
                    .scaleEffect(1.5)
                Text("Загрузка плейлиста...")
                    .foregroundColor(.secondary)
                    .padding(.top)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else {
            VStack(spacing: 16) {
                Image(systemName: "tv")
                    .font(.system(size: 48))
                    .foregroundColor(.secondary)
                Text("Введите URL плейлиста для начала")
                    .foregroundColor(.secondary)

                if let error = appState.playlistViewModel.errorMessage {
                    Text(error)
                        .foregroundColor(.red)
                        .font(.caption)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }

    private func filteredChannels(from playlist: Playlist) -> [Channel] {
        switch selectedSection {
        case .all:
            return playlist.channels
        case .favorites:
            return appState.favoritesManager.getFavoriteChannels(from: playlist.channels)
        case .recent:
            return appState.persistenceService.getRecentChannels(from: playlist.channels)
        case .group(let group):
            return group.channels
        }
    }
}

enum SidebarSection: Hashable {
    case all
    case favorites
    case recent
    case group(ChannelGroup)
}

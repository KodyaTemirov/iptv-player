import SwiftUI
import Combine

enum ChannelSortOrder: String, CaseIterable {
    case none = "По умолчанию"
    case nameAsc = "По имени (А-Я)"
    case nameDesc = "По имени (Я-А)"
    case group = "По категории"
}

struct ChannelListView: View {
    let channels: [Channel]
    @Binding var searchText: String
    @ObservedObject var playerViewModel: PlayerViewModel
    @ObservedObject var favoritesManager: FavoritesManager
    @ObservedObject var epgService: EPGService
    var title: String = "Каналы"

    @State private var debouncedSearchText: String = ""
    @State private var searchDebounceTask: Task<Void, Never>?
    @State private var sortOrder: ChannelSortOrder = .none

    private var filteredChannels: [Channel] {
        var result = channels

        // Apply search filter
        if !debouncedSearchText.isEmpty {
            result = result.filter {
                $0.name.localizedCaseInsensitiveContains(debouncedSearchText) ||
                $0.groupTitle.localizedCaseInsensitiveContains(debouncedSearchText)
            }
        }

        // Apply sorting
        switch sortOrder {
        case .none:
            break
        case .nameAsc:
            result.sort { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
        case .nameDesc:
            result.sort { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedDescending }
        case .group:
            result.sort {
                let groupCompare = $0.groupTitle.localizedCaseInsensitiveCompare($1.groupTitle)
                if groupCompare == .orderedSame {
                    return $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending
                }
                return groupCompare == .orderedAscending
            }
        }

        return result
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text(title)
                    .font(.headline)
                Spacer()

                Menu {
                    ForEach(ChannelSortOrder.allCases, id: \.self) { order in
                        Button(action: { sortOrder = order }) {
                            HStack {
                                Text(order.rawValue)
                                if sortOrder == order {
                                    Image(systemName: "checkmark")
                                }
                            }
                        }
                    }
                } label: {
                    Image(systemName: "arrow.up.arrow.down")
                        .foregroundColor(.secondary)
                }
                .menuStyle(.borderlessButton)
                .frame(width: 24)

                Text("\(filteredChannels.count) каналов")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            .padding(.horizontal)
            .padding(.top, 8)

            SearchBar(text: $searchText)
                .padding()

            if filteredChannels.isEmpty {
                emptyStateView
            } else {
                channelList
            }
        }
        .onChange(of: searchText) { newValue in
            searchDebounceTask?.cancel()
            searchDebounceTask = Task {
                try? await Task.sleep(nanoseconds: 300_000_000) // 300ms
                if !Task.isCancelled {
                    debouncedSearchText = newValue
                }
            }
        }
        .onAppear {
            debouncedSearchText = searchText
        }
    }

    private var channelList: some View {
        List(filteredChannels) { channel in
            ChannelRowView(
                channel: channel,
                isPlaying: playerViewModel.currentChannel?.id == channel.id,
                isFavorite: favoritesManager.isFavorite(channel),
                currentProgram: epgService.currentProgram(for: channel),
                onPlay: {
                    playerViewModel.play(channel: channel)
                },
                onFavorite: {
                    favoritesManager.toggleFavorite(channel)
                }
            )
        }
        .listStyle(.plain)
    }

    private var emptyStateView: some View {
        VStack(spacing: 12) {
            Image(systemName: searchText.isEmpty ? "tv" : "magnifyingglass")
                .font(.system(size: 32))
                .foregroundColor(.secondary)

            Text(searchText.isEmpty ? "Нет каналов" : "Ничего не найдено")
                .foregroundColor(.secondary)

            if !searchText.isEmpty {
                Button("Очистить поиск") {
                    searchText = ""
                }
                .buttonStyle(.link)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

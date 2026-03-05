import Foundation

struct Playlist: Identifiable, Codable, Equatable {
    static func == (lhs: Playlist, rhs: Playlist) -> Bool {
        lhs.id == rhs.id
    }

    let id: UUID
    let sourceURL: URL
    let name: String
    let channels: [Channel]
    let loadedAt: Date

    // Cached groups - computed once on init
    private let _groups: [ChannelGroup]

    init(
        id: UUID = UUID(),
        sourceURL: URL,
        name: String? = nil,
        channels: [Channel],
        loadedAt: Date = Date()
    ) {
        self.id = id
        self.sourceURL = sourceURL
        self.name = name ?? sourceURL.lastPathComponent
        self.channels = channels
        self.loadedAt = loadedAt

        // Pre-compute groups
        let grouped = Dictionary(grouping: channels) { $0.groupTitle }
        self._groups = grouped.map { ChannelGroup(name: $0.key, channels: $0.value) }
            .sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
    }

    var groups: [ChannelGroup] { _groups }

    var totalChannels: Int { channels.count }

    // Custom Codable implementation to handle _groups
    enum CodingKeys: String, CodingKey {
        case id, sourceURL, name, channels, loadedAt
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(UUID.self, forKey: .id)
        sourceURL = try container.decode(URL.self, forKey: .sourceURL)
        name = try container.decode(String.self, forKey: .name)
        channels = try container.decode([Channel].self, forKey: .channels)
        loadedAt = try container.decode(Date.self, forKey: .loadedAt)

        // Recompute groups after decoding
        let grouped = Dictionary(grouping: channels) { $0.groupTitle }
        _groups = grouped.map { ChannelGroup(name: $0.key, channels: $0.value) }
            .sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(id, forKey: .id)
        try container.encode(sourceURL, forKey: .sourceURL)
        try container.encode(name, forKey: .name)
        try container.encode(channels, forKey: .channels)
        try container.encode(loadedAt, forKey: .loadedAt)
    }
}

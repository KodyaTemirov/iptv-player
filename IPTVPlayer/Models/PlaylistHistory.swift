import Foundation

struct PlaylistHistoryItem: Identifiable, Codable {
    let id: UUID
    let url: URL
    let name: String
    let lastUsed: Date
    let channelCount: Int

    init(
        id: UUID = UUID(),
        url: URL,
        name: String? = nil,
        lastUsed: Date = Date(),
        channelCount: Int = 0
    ) {
        self.id = id
        self.url = url
        self.name = name ?? url.lastPathComponent
        self.lastUsed = lastUsed
        self.channelCount = channelCount
    }
}

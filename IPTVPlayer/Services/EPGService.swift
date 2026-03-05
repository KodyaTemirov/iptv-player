import Foundation
import Combine
import Compression

/// Service for loading and caching EPG data
@MainActor
class EPGService: ObservableObject {
    @Published var epgData: EPGData?
    @Published var isLoading = false
    @Published var errorMessage: String?
    @Published var lastUpdated: Date?

    private let parser = XMLTVParser()
    private let networkService: NetworkServiceProtocol
    private var loadTask: Task<Void, Never>?

    // Cache settings
    private let cacheDirectory: URL
    private let cacheFileName = "epg_cache.json"
    private let cacheMaxAge: TimeInterval = 6 * 60 * 60 // 6 hours

    init(networkService: NetworkServiceProtocol = NetworkService()) {
        self.networkService = networkService

        // Setup cache directory
        let paths = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)
        self.cacheDirectory = paths[0].appendingPathComponent("EPGCache")

        // Create cache directory if needed
        try? FileManager.default.createDirectory(at: cacheDirectory, withIntermediateDirectories: true)

        // Try to load from cache on init
        loadFromCache()
    }

    /// Load EPG from URL
    func loadEPG(from url: URL) async {
        loadTask?.cancel()

        isLoading = true
        errorMessage = nil

        loadTask = Task {
            do {
                try Task.checkCancellation()

                // Download EPG data
                let content = try await downloadEPG(from: url)

                try Task.checkCancellation()

                // Parse XMLTV
                let data = try parser.parse(content: content)

                self.epgData = EPGData(
                    programs: data.programs,
                    sourceURL: url
                )
                self.lastUpdated = Date()
                self.errorMessage = nil

                // Save to cache
                saveToCache()

            } catch is CancellationError {
                // Silently ignore cancellation
            } catch {
                self.errorMessage = error.localizedDescription
            }

            self.isLoading = false
        }

        await loadTask?.value
    }

    /// Cancel current loading
    func cancelLoading() {
        loadTask?.cancel()
        loadTask = nil
        isLoading = false
    }

    /// Get current program for a channel
    func currentProgram(for channel: Channel) -> EPGProgram? {
        guard let epgData = epgData else { return nil }

        // Try tvg-id first
        if let tvgId = channel.tvgId, !tvgId.isEmpty {
            if let program = epgData.currentProgram(for: tvgId) {
                return program
            }
        }

        // Try tvg-name
        if let tvgName = channel.tvgName, !tvgName.isEmpty {
            if let program = epgData.currentProgram(for: tvgName) {
                return program
            }
        }

        // Try channel name
        return epgData.currentProgram(for: channel.name)
    }

    /// Get next program for a channel
    func nextProgram(for channel: Channel) -> EPGProgram? {
        guard let epgData = epgData else { return nil }

        // Try tvg-id first
        if let tvgId = channel.tvgId, !tvgId.isEmpty {
            if let program = epgData.nextProgram(for: tvgId) {
                return program
            }
        }

        // Try tvg-name
        if let tvgName = channel.tvgName, !tvgName.isEmpty {
            if let program = epgData.nextProgram(for: tvgName) {
                return program
            }
        }

        // Try channel name
        return epgData.nextProgram(for: channel.name)
    }

    /// Get today's programs for a channel
    func todayPrograms(for channel: Channel) -> [EPGProgram] {
        guard let epgData = epgData else { return [] }

        // Try tvg-id first
        if let tvgId = channel.tvgId, !tvgId.isEmpty {
            let programs = epgData.todayPrograms(for: tvgId)
            if !programs.isEmpty { return programs }
        }

        // Try tvg-name
        if let tvgName = channel.tvgName, !tvgName.isEmpty {
            let programs = epgData.todayPrograms(for: tvgName)
            if !programs.isEmpty { return programs }
        }

        // Try channel name
        return epgData.todayPrograms(for: channel.name)
    }

    /// Check if EPG data is stale and needs refresh
    var needsRefresh: Bool {
        guard let lastUpdated = lastUpdated else { return true }
        return Date().timeIntervalSince(lastUpdated) > cacheMaxAge
    }

    // MARK: - Private Methods

    private func downloadEPG(from url: URL) async throws -> String {
        let data = try await networkService.fetchData(from: url)

        // Check if data is gzipped
        if isGzipped(data) {
            if let decompressed = decompress(data) {
                if let content = String(data: decompressed, encoding: .utf8) {
                    return content
                }
            }
            throw XMLTVParser.ParserError.invalidData
        }

        // Try as plain text
        if let content = String(data: data, encoding: .utf8) {
            return content
        }

        throw XMLTVParser.ParserError.invalidData
    }

    private func isGzipped(_ data: Data) -> Bool {
        guard data.count >= 2 else { return false }
        return data[0] == 0x1f && data[1] == 0x8b
    }

    private func decompress(_ data: Data) -> Data? {
        // Use Apple's Compression framework
        let decompressedSize = data.count * 10 // Estimate
        var decompressedData = Data(count: decompressedSize)

        let result = decompressedData.withUnsafeMutableBytes { destBuffer in
            data.withUnsafeBytes { srcBuffer in
                compression_decode_buffer(
                    destBuffer.bindMemory(to: UInt8.self).baseAddress!,
                    decompressedSize,
                    srcBuffer.bindMemory(to: UInt8.self).baseAddress!,
                    data.count,
                    nil,
                    COMPRESSION_ZLIB
                )
            }
        }

        guard result > 0 else { return nil }
        decompressedData.count = result
        return decompressedData
    }

    // MARK: - Cache

    private var cacheURL: URL {
        cacheDirectory.appendingPathComponent(cacheFileName)
    }

    private func saveToCache() {
        guard let epgData = epgData else { return }

        do {
            let encoder = JSONEncoder()
            encoder.dateEncodingStrategy = .iso8601
            let data = try encoder.encode(epgData)
            try data.write(to: cacheURL)
        } catch {
            print("Failed to save EPG cache: \(error)")
        }
    }

    private func loadFromCache() {
        guard FileManager.default.fileExists(atPath: cacheURL.path) else { return }

        do {
            let data = try Data(contentsOf: cacheURL)
            let decoder = JSONDecoder()
            decoder.dateDecodingStrategy = .iso8601
            let cached = try decoder.decode(EPGData.self, from: data)

            // Check if cache is still valid
            if Date().timeIntervalSince(cached.lastUpdated) < cacheMaxAge {
                self.epgData = cached
                self.lastUpdated = cached.lastUpdated
            }
        } catch {
            print("Failed to load EPG cache: \(error)")
        }
    }

    /// Clear cache
    func clearCache() {
        try? FileManager.default.removeItem(at: cacheURL)
        epgData = nil
        lastUpdated = nil
    }
}

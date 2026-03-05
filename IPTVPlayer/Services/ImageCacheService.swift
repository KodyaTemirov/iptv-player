import Foundation
import AppKit

actor ImageCacheService {
    static let shared = ImageCacheService()

    private let cache = NSCache<NSURL, NSImage>()
    private let fileManager = FileManager.default
    private let cacheDirectory: URL

    private init() {
        let cachesPath = fileManager.urls(for: .cachesDirectory, in: .userDomainMask).first!
        cacheDirectory = cachesPath.appendingPathComponent("IPTVPlayerImages", isDirectory: true)

        try? fileManager.createDirectory(at: cacheDirectory, withIntermediateDirectories: true)

        cache.countLimit = 200
        cache.totalCostLimit = 50 * 1024 * 1024 // 50 MB
    }

    func image(for url: URL) async -> NSImage? {
        // Check memory cache first
        if let cached = cache.object(forKey: url as NSURL) {
            return cached
        }

        // Check disk cache
        let filename = url.absoluteString.data(using: .utf8)!.base64EncodedString()
            .replacingOccurrences(of: "/", with: "_")
        let fileURL = cacheDirectory.appendingPathComponent(filename)

        if fileManager.fileExists(atPath: fileURL.path),
           let image = NSImage(contentsOf: fileURL) {
            cache.setObject(image, forKey: url as NSURL)
            return image
        }

        // Download image
        do {
            let (data, response) = try await URLSession.shared.data(from: url)

            guard let httpResponse = response as? HTTPURLResponse,
                  (200...299).contains(httpResponse.statusCode),
                  let image = NSImage(data: data) else {
                return nil
            }

            // Save to memory cache
            cache.setObject(image, forKey: url as NSURL)

            // Save to disk cache
            try? data.write(to: fileURL)

            return image
        } catch {
            return nil
        }
    }

    func clearCache() {
        cache.removeAllObjects()
        try? fileManager.removeItem(at: cacheDirectory)
        try? fileManager.createDirectory(at: cacheDirectory, withIntermediateDirectories: true)
    }
}

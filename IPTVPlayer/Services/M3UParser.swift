import Foundation

/// Result of M3U parsing containing channels and optional EPG URL
struct M3UParseResult {
    let channels: [Channel]
    let epgURL: URL?
}

class M3UParser {
    enum ParserError: LocalizedError {
        case invalidFormat
        case emptyPlaylist
        case invalidURL(String)

        var errorDescription: String? {
            switch self {
            case .invalidFormat:
                return "Неверный формат M3U файла"
            case .emptyPlaylist:
                return "Плейлист пуст"
            case .invalidURL(let url):
                return "Неверный URL: \(url)"
            }
        }
    }

    // Pre-compiled regex patterns for better performance
    private let tvgIdRegex: NSRegularExpression?
    private let tvgNameRegex: NSRegularExpression?
    private let tvgLogoRegex: NSRegularExpression?
    private let groupTitleRegex: NSRegularExpression?
    private let urlTvgRegex: NSRegularExpression?
    private let xTvgUrlRegex: NSRegularExpression?

    init() {
        tvgIdRegex = try? NSRegularExpression(pattern: #"tvg-id="([^"]*)""#, options: [])
        tvgNameRegex = try? NSRegularExpression(pattern: #"tvg-name="([^"]*)""#, options: [])
        tvgLogoRegex = try? NSRegularExpression(pattern: #"tvg-logo="([^"]*)""#, options: [])
        groupTitleRegex = try? NSRegularExpression(pattern: #"group-title="([^"]*)""#, options: [])
        urlTvgRegex = try? NSRegularExpression(pattern: #"url-tvg="([^"]*)""#, options: [])
        xTvgUrlRegex = try? NSRegularExpression(pattern: #"x-tvg-url="([^"]*)""#, options: [])
    }

    /// Parse M3U content and return only channels (backward compatible)
    func parse(content: String) throws -> [Channel] {
        return try parseWithEPG(content: content).channels
    }

    /// Parse M3U content and return channels with optional EPG URL
    func parseWithEPG(content: String) throws -> M3UParseResult {
        let lines = content.components(separatedBy: .newlines)

        guard let headerLine = lines.first, headerLine.contains("#EXTM3U") else {
            throw ParserError.invalidFormat
        }

        // Extract EPG URL from header
        let epgURL = extractEPGURL(from: headerLine)

        var channels: [Channel] = []
        var currentExtInf: String?
        var currentExtGrp: String?

        for line in lines {
            let trimmedLine = line.trimmingCharacters(in: .whitespaces)

            if trimmedLine.hasPrefix("#EXTINF:") {
                currentExtInf = trimmedLine
            } else if trimmedLine.hasPrefix("#EXTGRP:") {
                // Extract group from #EXTGRP: line
                currentExtGrp = String(trimmedLine.dropFirst("#EXTGRP:".count)).trimmingCharacters(in: .whitespaces)
            } else if !trimmedLine.isEmpty && !trimmedLine.hasPrefix("#") {
                if let extInf = currentExtInf {
                    if let channel = parseChannel(extInf: extInf, streamURL: trimmedLine, extGrp: currentExtGrp) {
                        channels.append(channel)
                    }
                }
                currentExtInf = nil
                currentExtGrp = nil
            }
        }

        guard !channels.isEmpty else {
            throw ParserError.emptyPlaylist
        }

        return M3UParseResult(channels: channels, epgURL: epgURL)
    }

    /// Extract EPG URL from #EXTM3U header line
    private func extractEPGURL(from headerLine: String) -> URL? {
        // Try url-tvg first
        if let urlString = extractAttribute(from: headerLine, regex: urlTvgRegex),
           !urlString.isEmpty,
           let url = URL(string: urlString) {
            return url
        }

        // Try x-tvg-url as fallback
        if let urlString = extractAttribute(from: headerLine, regex: xTvgUrlRegex),
           !urlString.isEmpty,
           let url = URL(string: urlString) {
            return url
        }

        return nil
    }

    private func parseChannel(extInf: String, streamURL: String, extGrp: String? = nil) -> Channel? {
        guard let url = URL(string: streamURL.trimmingCharacters(in: .whitespaces)) else {
            return nil
        }

        let tvgId = extractAttribute(from: extInf, regex: tvgIdRegex)
        let tvgName = extractAttribute(from: extInf, regex: tvgNameRegex)
        let logoURLString = extractAttribute(from: extInf, regex: tvgLogoRegex)
        // Prefer group-title from EXTINF, fallback to EXTGRP, then default
        let groupTitle = extractAttribute(from: extInf, regex: groupTitleRegex) ?? extGrp ?? "Без категории"
        let channelName = extractChannelName(from: extInf) ?? "Неизвестный канал"

        let logoURL: URL?
        if let logoString = logoURLString, !logoString.isEmpty {
            logoURL = URL(string: logoString)
        } else {
            logoURL = nil
        }

        return Channel(
            name: channelName,
            streamURL: url,
            logoURL: logoURL,
            groupTitle: groupTitle,
            tvgId: tvgId,
            tvgName: tvgName
        )
    }

    private func extractAttribute(from line: String, regex: NSRegularExpression?) -> String? {
        guard let regex = regex else { return nil }

        let range = NSRange(line.startIndex..., in: line)
        guard let match = regex.firstMatch(in: line, options: [], range: range) else {
            return nil
        }

        guard let captureRange = Range(match.range(at: 1), in: line) else {
            return nil
        }

        return String(line[captureRange])
    }

    private func extractChannelName(from line: String) -> String? {
        guard let commaIndex = line.lastIndex(of: ",") else {
            return nil
        }

        let nameStartIndex = line.index(after: commaIndex)
        let name = String(line[nameStartIndex...]).trimmingCharacters(in: .whitespaces)

        return name.isEmpty ? nil : name
    }
}

import Foundation

/// Parser for XMLTV format EPG data
class XMLTVParser: NSObject, XMLParserDelegate {

    enum ParserError: LocalizedError {
        case invalidData
        case parsingFailed(String)

        var errorDescription: String? {
            switch self {
            case .invalidData:
                return "Неверный формат XMLTV данных"
            case .parsingFailed(let message):
                return "Ошибка парсинга EPG: \(message)"
            }
        }
    }

    private var programs: [String: [EPGProgram]] = [:]
    private var channels: [String: XMLTVChannel] = [:]

    // Current parsing state
    private var currentElement = ""
    private var currentChannelId = ""
    private var currentProgramChannelId = ""
    private var currentTitle = ""
    private var currentDescription = ""
    private var currentCategory = ""
    private var currentIcon: URL?
    private var currentStart: Date?
    private var currentStop: Date?
    private var currentDisplayName = ""

    // Date formatter for XMLTV dates (e.g., "20240115120000 +0300")
    private lazy var dateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyyMMddHHmmss Z"
        formatter.locale = Locale(identifier: "en_US_POSIX")
        return formatter
    }()

    // Alternative date formatter without timezone
    private lazy var altDateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyyMMddHHmmss"
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = TimeZone.current
        return formatter
    }()

    /// Parse XMLTV data from string content
    func parse(content: String) throws -> EPGData {
        guard let data = content.data(using: .utf8) else {
            throw ParserError.invalidData
        }
        return try parse(data: data)
    }

    /// Parse XMLTV data from Data
    func parse(data: Data) throws -> EPGData {
        // Reset state
        programs = [:]
        channels = [:]
        currentElement = ""

        let parser = XMLParser(data: data)
        parser.delegate = self
        parser.shouldProcessNamespaces = false
        parser.shouldReportNamespacePrefixes = false

        guard parser.parse() else {
            if let error = parser.parserError {
                throw ParserError.parsingFailed(error.localizedDescription)
            }
            throw ParserError.invalidData
        }

        return EPGData(programs: programs)
    }

    // MARK: - XMLParserDelegate

    func parser(_ parser: XMLParser, didStartElement elementName: String, namespaceURI: String?, qualifiedName qName: String?, attributes attributeDict: [String: String] = [:]) {
        currentElement = elementName

        switch elementName {
        case "channel":
            currentChannelId = attributeDict["id"] ?? ""
            currentDisplayName = ""
            currentIcon = nil

        case "programme":
            currentProgramChannelId = attributeDict["channel"] ?? ""
            currentTitle = ""
            currentDescription = ""
            currentCategory = ""
            currentIcon = nil

            if let startStr = attributeDict["start"] {
                currentStart = parseDate(startStr)
            }
            if let stopStr = attributeDict["stop"] {
                currentStop = parseDate(stopStr)
            }

        case "icon":
            if let src = attributeDict["src"], let url = URL(string: src) {
                currentIcon = url
            }

        default:
            break
        }
    }

    func parser(_ parser: XMLParser, foundCharacters string: String) {
        let trimmed = string.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }

        switch currentElement {
        case "display-name":
            currentDisplayName += trimmed
        case "title":
            currentTitle += trimmed
        case "desc":
            currentDescription += trimmed
        case "category":
            currentCategory += trimmed
        default:
            break
        }
    }

    func parser(_ parser: XMLParser, didEndElement elementName: String, namespaceURI: String?, qualifiedName qName: String?) {
        switch elementName {
        case "channel":
            if !currentChannelId.isEmpty {
                channels[currentChannelId] = XMLTVChannel(
                    id: currentChannelId,
                    displayName: currentDisplayName,
                    icon: currentIcon
                )
            }
            currentChannelId = ""

        case "programme":
            if !currentProgramChannelId.isEmpty,
               let start = currentStart,
               let stop = currentStop {
                let program = EPGProgram(
                    id: UUID().uuidString,
                    channelId: currentProgramChannelId,
                    title: currentTitle.isEmpty ? "Без названия" : currentTitle,
                    description: currentDescription.isEmpty ? nil : currentDescription,
                    startTime: start,
                    endTime: stop,
                    category: currentCategory.isEmpty ? nil : currentCategory,
                    icon: currentIcon
                )

                if programs[currentProgramChannelId] == nil {
                    programs[currentProgramChannelId] = []
                }
                programs[currentProgramChannelId]?.append(program)
            }
            currentProgramChannelId = ""
            currentStart = nil
            currentStop = nil

        default:
            break
        }

        currentElement = ""
    }

    // MARK: - Helpers

    private func parseDate(_ dateString: String) -> Date? {
        // Try with timezone first
        if let date = dateFormatter.date(from: dateString) {
            return date
        }

        // Try without timezone
        let cleaned = dateString.components(separatedBy: " ").first ?? dateString
        return altDateFormatter.date(from: cleaned)
    }
}

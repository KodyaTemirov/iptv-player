import Foundation

struct RecommendedPlaylist: Identifiable, Codable {
    let id: String
    let name: String
    let url: URL
    let category: String?

    init(name: String, url: URL, category: String? = nil) {
        self.id = url.absoluteString
        self.name = name
        self.url = url
        self.category = category
    }
}

@MainActor
class PlaylistRecommendationsService: ObservableObject {
    @Published var recommendations: [RecommendedPlaylist] = []
    @Published var isLoading = false
    @Published var errorMessage: String?

    private let sourceURL = URL(string: "http://rafail1982.uz/m/pl/")!
    private let networkService: NetworkServiceProtocol

    init(networkService: NetworkServiceProtocol = NetworkService()) {
        self.networkService = networkService
        loadBuiltInRecommendations()
    }

    /// Load built-in recommendations (fallback)
    private func loadBuiltInRecommendations() {
        recommendations = [
            // Бесплатное
            RecommendedPlaylist(name: "Free TV", url: URL(string: "http://rafail1982.uz/playlists/FREETV.m3u")!, category: "Бесплатное"),
            RecommendedPlaylist(name: "Народ", url: URL(string: "http://rafail1982.uz/playlists/NAROD.m3u")!, category: "Бесплатное"),

            // Россия
            RecommendedPlaylist(name: "Россия", url: URL(string: "http://rafail1982.uz/playlists/RU.m3u")!, category: "Россия"),
            RecommendedPlaylist(name: "НТВ", url: URL(string: "http://rafail1982.uz/playlists/NTV.m3u")!, category: "Россия"),
            RecommendedPlaylist(name: "НТВ 2", url: URL(string: "http://rafail1982.uz/playlists/NTV2.m3u")!, category: "Россия"),
            RecommendedPlaylist(name: "Run TV", url: URL(string: "http://rafail1982.uz/playlists/RUNTV.m3u")!, category: "Россия"),

            // Спорт
            RecommendedPlaylist(name: "Спорт", url: URL(string: "http://rafail1982.uz/playlists/SPORT.m3u")!, category: "Спорт"),

            // Фильмы
            RecommendedPlaylist(name: "Кинозал", url: URL(string: "http://rafail1982.uz/playlists/KINOZAL.m3u")!, category: "Фильмы"),

            // Музыка
            RecommendedPlaylist(name: "Музыка", url: URL(string: "http://rafail1982.uz/playlists/MUSIC.m3u")!, category: "Музыка"),

            // Микс
            RecommendedPlaylist(name: "Mix 2", url: URL(string: "http://rafail1982.uz/playlists/MIX2.m3u")!, category: "Микс"),
            RecommendedPlaylist(name: "Mix 3", url: URL(string: "http://rafail1982.uz/playlists/MIX3.m3u")!, category: "Микс"),
            RecommendedPlaylist(name: "Винегрет", url: URL(string: "http://rafail1982.uz/playlists/VENEGRET.m3u")!, category: "Микс"),

            // Спутниковое
            RecommendedPlaylist(name: "TV SAT", url: URL(string: "http://rafail1982.uz/playlists/TVSAT.m3u")!, category: "Спутниковое"),
            RecommendedPlaylist(name: "Телецифра", url: URL(string: "http://rafail1982.uz/playlists/TELECIFRA.m3u")!, category: "Спутниковое"),

            // Страны
            RecommendedPlaylist(name: "Узбекистан", url: URL(string: "http://rafail1982.uz/playlists/UZ.m3u")!, category: "Страны"),
            RecommendedPlaylist(name: "Казахстан", url: URL(string: "http://rafail1982.uz/playlists/KZ.m3u")!, category: "Страны"),
            RecommendedPlaylist(name: "Таджикистан", url: URL(string: "http://rafail1982.uz/playlists/TJ.m3u")!, category: "Страны"),
            RecommendedPlaylist(name: "Азербайджан", url: URL(string: "http://rafail1982.uz/playlists/AZ.m3u")!, category: "Страны"),

            // Авторские
            RecommendedPlaylist(name: "Rafail", url: URL(string: "http://rafail1982.uz/playlists/RAFAIL.m3u")!, category: "Авторские"),
            RecommendedPlaylist(name: "Котяра", url: URL(string: "http://rafail1982.uz/playlists/KOTYARA.m3u")!, category: "Авторские"),
            RecommendedPlaylist(name: "Raimond", url: URL(string: "http://rafail1982.uz/playlists/RAIMOND.m3u")!, category: "Авторские"),
            RecommendedPlaylist(name: "Dimonovich", url: URL(string: "http://rafail1982.uz/playlists/DIMONOVICH.m3u")!, category: "Авторские"),
            RecommendedPlaylist(name: "Dmitriy", url: URL(string: "http://rafail1982.uz/playlists/DMITRIY.m3u")!, category: "Авторские"),
            RecommendedPlaylist(name: "Akila", url: URL(string: "http://rafail1982.uz/playlists/AKILA.m3u")!, category: "Авторские"),
            RecommendedPlaylist(name: "Verona", url: URL(string: "http://rafail1982.uz/playlists/VERONA.m3u")!, category: "Авторские"),
            RecommendedPlaylist(name: "Doramir", url: URL(string: "http://rafail1982.uz/playlists/DORAMIR.m3u")!, category: "Авторские"),
            RecommendedPlaylist(name: "Lubitel", url: URL(string: "http://rafail1982.uz/playlists/LUBITEL.m3u")!, category: "Авторские"),

            // Другое
            RecommendedPlaylist(name: "Main", url: URL(string: "http://rafail1982.uz/playlists/MAIN.m3u")!, category: "Другое"),
            RecommendedPlaylist(name: "Get TV", url: URL(string: "http://rafail1982.uz/playlists/GET.m3u")!, category: "Другое"),
            RecommendedPlaylist(name: "Home TV", url: URL(string: "http://rafail1982.uz/playlists/HOMTV.m3u")!, category: "Другое"),
            RecommendedPlaylist(name: "My TV", url: URL(string: "http://rafail1982.uz/playlists/MYTV.m3u")!, category: "Другое"),
            RecommendedPlaylist(name: "Agregator", url: URL(string: "http://rafail1982.uz/playlists/AGREGATOR.m3u")!, category: "Другое"),
            RecommendedPlaylist(name: "Shared", url: URL(string: "http://rafail1982.uz/playlists/SHARED.m3u")!, category: "Другое"),
            RecommendedPlaylist(name: "Logo TV", url: URL(string: "http://rafail1982.uz/playlists/LOGO.m3u")!, category: "Другое"),
            RecommendedPlaylist(name: "Website", url: URL(string: "http://rafail1982.uz/playlists/WEBSITE.m3u")!, category: "Другое"),
            RecommendedPlaylist(name: "List 1", url: URL(string: "http://rafail1982.uz/playlists/LIST1.m3u")!, category: "Другое"),
            RecommendedPlaylist(name: "List 2", url: URL(string: "http://rafail1982.uz/playlists/LIST2.m3u")!, category: "Другое"),
            RecommendedPlaylist(name: "List 3", url: URL(string: "http://rafail1982.uz/playlists/LIST3.m3u")!, category: "Другое"),
            RecommendedPlaylist(name: "Smolnp", url: URL(string: "http://rafail1982.uz/playlists/SMOLNP.m3u")!, category: "Другое"),
            RecommendedPlaylist(name: "Test", url: URL(string: "http://rafail1982.uz/playlists/TEST.m3u")!, category: "Другое"),
        ]
    }

    /// Fetch recommendations from remote source
    func fetchRecommendations() async {
        isLoading = true
        errorMessage = nil

        do {
            let html = try await networkService.fetchPlaylist(from: sourceURL)
            let playlists = parsePlaylistsFromHTML(html)

            if !playlists.isEmpty {
                recommendations = playlists
            }
        } catch {
            errorMessage = "Не удалось загрузить рекомендации"
        }

        isLoading = false
    }

    /// Parse playlist URLs from HTML page
    private func parsePlaylistsFromHTML(_ html: String) -> [RecommendedPlaylist] {
        var playlists: [RecommendedPlaylist] = []

        // Pattern: value="http://.../*.m3u"
        let pattern = #"value="(http[^"]+\.m3u8?)"[^>]*id="([^"]+)-input""#

        guard let regex = try? NSRegularExpression(pattern: pattern, options: []) else {
            return playlists
        }

        let range = NSRange(html.startIndex..., in: html)
        let matches = regex.matches(in: html, options: [], range: range)

        for match in matches {
            guard match.numberOfRanges >= 3,
                  let urlRange = Range(match.range(at: 1), in: html),
                  let idRange = Range(match.range(at: 2), in: html) else {
                continue
            }

            let urlString = String(html[urlRange])
            let id = String(html[idRange])

            guard let url = URL(string: urlString) else { continue }

            let name = formatPlaylistName(from: id)
            let category = categorizePlaylist(id: id)

            playlists.append(RecommendedPlaylist(name: name, url: url, category: category))
        }

        // If regex parsing failed, try simpler approach
        if playlists.isEmpty {
            playlists = parseSimple(html)
        }

        return playlists
    }

    /// Simple parsing fallback
    private func parseSimple(_ html: String) -> [RecommendedPlaylist] {
        var playlists: [RecommendedPlaylist] = []
        let lines = html.components(separatedBy: .newlines)

        for line in lines {
            if line.contains(".m3u") && line.contains("value=") {
                // Extract URL from value="..."
                if let startRange = line.range(of: "value=\""),
                   let endRange = line.range(of: ".m3u", range: startRange.upperBound..<line.endIndex) {
                    let urlEndIndex = line.index(endRange.upperBound, offsetBy: 0)
                    let urlString = String(line[startRange.upperBound..<urlEndIndex])

                    if let url = URL(string: urlString) {
                        let name = url.deletingPathExtension().lastPathComponent
                        playlists.append(RecommendedPlaylist(
                            name: formatPlaylistName(from: name),
                            url: url,
                            category: categorizePlaylist(id: name.lowercased())
                        ))
                    }
                }
            }
        }

        return playlists
    }

    /// Format playlist name from ID
    private func formatPlaylistName(from id: String) -> String {
        let nameMap: [String: String] = [
            "free": "Free TV",
            "freetv": "Free TV",
            "get": "Get TV",
            "kinozal": "Кинозал",
            "sport": "Спорт",
            "tvsat": "TV SAT",
            "ntv": "НТВ",
            "ntv2": "НТВ 2",
            "kotyara": "Котяра",
            "smotrim": "Смотрим",
            "ru": "Россия",
            "mix2": "Mix 2",
            "mix3": "Mix 3",
            "test": "Test",
            "smolnp": "Smolnp",
            "logo": "Logo TV",
            "list1": "List 1",
            "list2": "List 2",
            "list3": "List 3",
            "main": "Main",
            "website": "Website",
            "music": "Музыка",
            "shared": "Shared",
            "runtv": "Run TV",
            "raimond": "Raimond",
            "telecifra": "Телецифра",
            "venegret": "Винегрет"
        ]

        return nameMap[id.lowercased()] ?? id.capitalized
    }

    /// Categorize playlist by ID
    private func categorizePlaylist(id: String) -> String {
        let lowerId = id.lowercased()

        // Страны
        if ["uz", "kz", "tj", "az"].contains(lowerId) {
            return "Страны"
        }

        // Авторские (по именам)
        let authorNames = ["rafail", "kotyara", "raimond", "dimonovich", "dmitriy", "akila", "verona", "doramir", "lubitel"]
        if authorNames.contains(lowerId) {
            return "Авторские"
        }

        if lowerId.contains("sport") {
            return "Спорт"
        } else if lowerId.contains("music") {
            return "Музыка"
        } else if lowerId.contains("kino") || lowerId.contains("film") {
            return "Фильмы"
        } else if lowerId.contains("ru") || lowerId.contains("ntv") || lowerId.contains("smotrim") || lowerId.contains("runtv") {
            return "Россия"
        } else if lowerId.contains("mix") || lowerId.contains("venegret") {
            return "Микс"
        } else if lowerId.contains("free") || lowerId.contains("narod") {
            return "Бесплатное"
        } else if lowerId.contains("sat") || lowerId.contains("telecifra") {
            return "Спутниковое"
        } else {
            return "Другое"
        }
    }
}

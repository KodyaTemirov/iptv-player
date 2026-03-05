import Foundation
import Network

protocol NetworkServiceProtocol {
    func fetchPlaylist(from url: URL) async throws -> String
    func fetchData(from url: URL) async throws -> Data
    var isNetworkAvailable: Bool { get }
}

class NetworkService: NetworkServiceProtocol {
    enum NetworkError: LocalizedError {
        case invalidResponse
        case httpError(Int)
        case decodingError
        case networkUnavailable
        case timeout
        case invalidURL
        case cancelled

        var errorDescription: String? {
            switch self {
            case .invalidResponse:
                return "Неверный ответ сервера"
            case .httpError(let code):
                return "Ошибка HTTP: \(code)"
            case .decodingError:
                return "Ошибка декодирования данных"
            case .networkUnavailable:
                return "Нет подключения к интернету. Проверьте соединение."
            case .timeout:
                return "Время ожидания истекло. Сервер не отвечает."
            case .invalidURL:
                return "Неверный формат URL"
            case .cancelled:
                return "Загрузка отменена"
            }
        }
    }

    private let session: URLSession
    private let monitor = NWPathMonitor()
    private var _isNetworkAvailable = true

    var isNetworkAvailable: Bool {
        return _isNetworkAvailable
    }

    init(session: URLSession = .shared) {
        self.session = session
        setupNetworkMonitor()
    }

    private func setupNetworkMonitor() {
        monitor.pathUpdateHandler = { [weak self] path in
            self?._isNetworkAvailable = (path.status == .satisfied)
        }
        monitor.start(queue: DispatchQueue.global(qos: .background))
    }

    deinit {
        monitor.cancel()
    }

    func fetchPlaylist(from url: URL) async throws -> String {
        // Check network availability
        guard isNetworkAvailable else {
            throw NetworkError.networkUnavailable
        }

        var request = URLRequest(url: url)
        request.timeoutInterval = 30
        request.setValue("IPTVPlayer/1.0", forHTTPHeaderField: "User-Agent")

        do {
            let (data, response) = try await session.data(for: request)

            guard let httpResponse = response as? HTTPURLResponse else {
                throw NetworkError.invalidResponse
            }

            guard (200...299).contains(httpResponse.statusCode) else {
                throw NetworkError.httpError(httpResponse.statusCode)
            }

            if let content = String(data: data, encoding: .utf8) {
                return content
            }

            let windowsCP1251 = String.Encoding(
                rawValue: CFStringConvertEncodingToNSStringEncoding(
                    CFStringEncoding(CFStringEncodings.windowsCyrillic.rawValue)
                )
            )
            if let content = String(data: data, encoding: windowsCP1251) {
                return content
            }

            if let content = String(data: data, encoding: .isoLatin1) {
                return content
            }

            throw NetworkError.decodingError
        } catch let error as URLError {
            switch error.code {
            case .timedOut:
                throw NetworkError.timeout
            case .cancelled:
                throw NetworkError.cancelled
            case .notConnectedToInternet, .networkConnectionLost:
                throw NetworkError.networkUnavailable
            default:
                throw error
            }
        }
    }

    func fetchData(from url: URL) async throws -> Data {
        // Check network availability
        guard isNetworkAvailable else {
            throw NetworkError.networkUnavailable
        }

        var request = URLRequest(url: url)
        request.timeoutInterval = 60 // EPG files can be large
        request.setValue("IPTVPlayer/1.0", forHTTPHeaderField: "User-Agent")

        do {
            let (data, response) = try await session.data(for: request)

            guard let httpResponse = response as? HTTPURLResponse else {
                throw NetworkError.invalidResponse
            }

            guard (200...299).contains(httpResponse.statusCode) else {
                throw NetworkError.httpError(httpResponse.statusCode)
            }

            return data
        } catch let error as URLError {
            switch error.code {
            case .timedOut:
                throw NetworkError.timeout
            case .cancelled:
                throw NetworkError.cancelled
            case .notConnectedToInternet, .networkConnectionLost:
                throw NetworkError.networkUnavailable
            default:
                throw error
            }
        }
    }

    static func validateURL(_ urlString: String) -> Bool {
        guard let url = URL(string: urlString.trimmingCharacters(in: .whitespaces)) else {
            return false
        }
        return url.scheme == "http" || url.scheme == "https"
    }
}

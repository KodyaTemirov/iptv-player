import Foundation

/// Single TV program entry
struct EPGProgram: Codable, Identifiable {
    let id: String
    let channelId: String  // Maps to tvg-id from M3U
    let title: String
    let description: String?
    let startTime: Date
    let endTime: Date
    let category: String?
    let icon: URL?

    /// Check if program is currently playing
    var isNow: Bool {
        let now = Date()
        return startTime <= now && endTime > now
    }

    /// Check if program is next
    func isNext(after current: EPGProgram?) -> Bool {
        guard let current = current else { return false }
        return startTime == current.endTime
    }

    /// Progress of the current program (0.0 to 1.0)
    var progress: Double {
        let now = Date()
        let total = endTime.timeIntervalSince(startTime)
        let elapsed = now.timeIntervalSince(startTime)
        return min(max(elapsed / total, 0), 1)
    }

    /// Remaining time string
    var remainingTimeString: String {
        let now = Date()
        let remaining = endTime.timeIntervalSince(now)
        if remaining <= 0 { return "Завершено" }

        let minutes = Int(remaining / 60)
        if minutes < 60 {
            return "Осталось \(minutes) мин"
        } else {
            let hours = minutes / 60
            let mins = minutes % 60
            return "Осталось \(hours) ч \(mins) мин"
        }
    }

    /// Time range string (e.g., "20:00 - 21:30")
    var timeRangeString: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm"
        return "\(formatter.string(from: startTime)) - \(formatter.string(from: endTime))"
    }
}

/// Container for all EPG data
struct EPGData: Codable {
    let programs: [String: [EPGProgram]]  // channelId -> programs
    let lastUpdated: Date
    let sourceURL: URL?

    init(programs: [String: [EPGProgram]], sourceURL: URL? = nil) {
        self.programs = programs
        self.lastUpdated = Date()
        self.sourceURL = sourceURL
    }

    /// Get current program for channel
    func currentProgram(for channelId: String) -> EPGProgram? {
        guard let channelPrograms = programs[channelId] else { return nil }
        return channelPrograms.first { $0.isNow }
    }

    /// Get next program for channel
    func nextProgram(for channelId: String) -> EPGProgram? {
        guard let channelPrograms = programs[channelId] else { return nil }
        let current = currentProgram(for: channelId)
        return channelPrograms.first { $0.isNext(after: current) }
    }

    /// Get programs for today for a channel
    func todayPrograms(for channelId: String) -> [EPGProgram] {
        guard let channelPrograms = programs[channelId] else { return [] }

        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        let tomorrow = calendar.date(byAdding: .day, value: 1, to: today)!

        return channelPrograms.filter { program in
            program.startTime >= today && program.startTime < tomorrow
        }.sorted { $0.startTime < $1.startTime }
    }
}

/// XMLTV channel info (used during parsing)
struct XMLTVChannel {
    let id: String
    let displayName: String
    let icon: URL?
}

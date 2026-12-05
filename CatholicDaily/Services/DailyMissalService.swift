import Foundation

/// Readings for days LitCal leaves empty. The dev LitCal year currently
/// carries ferial readings only, so Sundays and solemnities need a second
/// source. The Daily Missal publishes the General Roman Calendar readings by
/// date for 1900 through 2100.
actor DailyMissalService {
    private let session: URLSession
    private let base = "https://thedailymissal.com/api/v1/day"

    init(session: URLSession = .shared) {
        self.session = session
    }

    func readings(for date: Date) async throws -> LiturgicalEntry.Readings {
        guard let url = URL(string: "\(base)/\(Self.keyFormatter.string(from: date)).json?cal=general") else {
            throw URLError(.badURL)
        }
        var request = URLRequest(url: url)
        request.timeoutInterval = 20
        request.cachePolicy = .reloadRevalidatingCacheData
        request.setValue("CatholicDaily/1.0", forHTTPHeaderField: "User-Agent")

        let (data, response) = try await session.data(for: request)
        guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode) else {
            throw URLError(.badServerResponse)
        }
        return try Self.decode(data)
    }

    /// Split out so the payload can be checked without a network.
    static func decode(_ data: Data) throws -> LiturgicalEntry.Readings {
        let payload = try JSONDecoder().decode(Payload.self, from: data)
        var readings = LiturgicalEntry.Readings()
        for item in payload.ordinaryForm?.readings ?? [] {
            let citation = item.citation ?? item.alternatives?.first ?? ""
            switch item.kind {
            case "first": readings.firstReading = citation
            case "psalm": readings.psalm = citation
            case "second": readings.secondReading = citation
            case "gospel": readings.gospel = citation
            case "acclamation": readings.acclamation = citation
            default: break
            }
        }
        return readings
    }

    private static let keyFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = .current
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter
    }()

    struct Payload: Decodable {
        let ordinaryForm: OrdinaryForm?

        struct OrdinaryForm: Decodable {
            let readings: [Reading]?
        }

        struct Reading: Decodable {
            let kind: String
            let citation: String?
            let alternatives: [String]?
        }
    }
}

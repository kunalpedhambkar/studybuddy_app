import Foundation

enum PublicAPIService {
    struct OpenMeteo: Decodable {
        struct Hourly: Decodable { let temperature_2m: [Double] }
        let hourly: Hourly
    }

    /// Production call (used by the app). Tests use the overload with injected session.
    static func fetchMelbourneTemp() async throws -> Double {
        let url = URL(string: "https://api.open-meteo.com/v1/forecast?latitude=-37.8136&longitude=144.9631&hourly=temperature_2m")!
        let (data, _) = try await URLSession.shared.data(from: url)
        let decoded = try JSONDecoder().decode(OpenMeteo.self, from: data)
        return decoded.hourly.temperature_2m.first ?? .nan
    }
}

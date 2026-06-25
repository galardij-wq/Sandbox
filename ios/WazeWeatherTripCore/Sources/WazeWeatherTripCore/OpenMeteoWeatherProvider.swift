import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif

/// Default weather provider: Open-Meteo's free forecast API. Requires no API key, which keeps
/// the app fully functional out of the box before Apple WeatherKit credentials are configured.
/// See AppleWeatherKitProvider in the iOS app target for the production Apple Weather adapter.
public struct OpenMeteoWeatherProvider: WeatherProvider {
    private let session: URLSession
    private let baseURL: URL

    public init(session: URLSession = .shared, baseURL: URL = URL(string: "https://api.open-meteo.com/v1/forecast")!) {
        self.session = session
        self.baseURL = baseURL
    }

    public func forecast(at coordinate: Coordinate, at date: Date) async throws -> WeatherSnapshot {
        let url = try requestURL(for: coordinate)
        let (data, response) = try await session.data(for: URLRequest(url: url))

        guard let httpResponse = response as? HTTPURLResponse, (200..<300).contains(httpResponse.statusCode) else {
            throw WeatherProviderError.invalidResponse
        }

        let payload = try JSONDecoder().decode(OpenMeteoResponse.self, from: data)
        return try Self.snapshot(closestTo: date, in: payload)
    }

    func requestURL(for coordinate: Coordinate) throws -> URL {
        guard var components = URLComponents(url: baseURL, resolvingAgainstBaseURL: false) else {
            throw WeatherProviderError.invalidResponse
        }
        components.queryItems = [
            URLQueryItem(name: "latitude", value: String(coordinate.latitude)),
            URLQueryItem(name: "longitude", value: String(coordinate.longitude)),
            URLQueryItem(
                name: "hourly",
                value: "temperature_2m,apparent_temperature,precipitation_probability,precipitation,weathercode,windspeed_10m,windgusts_10m,visibility"
            ),
            URLQueryItem(name: "timezone", value: "UTC"),
            URLQueryItem(name: "forecast_days", value: "16")
        ]
        guard let url = components.url else {
            throw WeatherProviderError.invalidResponse
        }
        return url
    }

    static func snapshot(closestTo date: Date, in payload: OpenMeteoResponse) throws -> WeatherSnapshot {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd'T'HH:mm"
        formatter.timeZone = TimeZone(identifier: "UTC")
        formatter.locale = Locale(identifier: "en_US_POSIX")

        let times = payload.hourly.time.compactMap { formatter.date(from: $0) }
        guard !times.isEmpty else { throw WeatherProviderError.noData }

        var closestIndex = 0
        var smallestDifference = Double.greatestFiniteMagnitude
        for (index, time) in times.enumerated() {
            let difference = abs(time.timeIntervalSince(date))
            if difference < smallestDifference {
                smallestDifference = difference
                closestIndex = index
            }
        }

        let hourly = payload.hourly
        guard closestIndex < hourly.temperature_2m.count else { throw WeatherProviderError.noData }

        let condition = TripWeatherCondition(wmoCode: hourly.weathercode[safe: closestIndex] ?? -1)

        return WeatherSnapshot(
            temperatureC: hourly.temperature_2m[closestIndex],
            feelsLikeC: hourly.apparent_temperature[safe: closestIndex],
            condition: condition,
            precipitationChance: (hourly.precipitation_probability[safe: closestIndex] ?? 0) / 100.0,
            precipitationMm: hourly.precipitation[safe: closestIndex],
            windSpeedKph: hourly.windspeed_10m[safe: closestIndex],
            windGustKph: hourly.windgusts_10m[safe: closestIndex],
            visibilityMeters: hourly.visibility[safe: closestIndex]
        )
    }
}

struct OpenMeteoResponse: Codable {
    struct Hourly: Codable {
        let time: [String]
        let temperature_2m: [Double]
        let apparent_temperature: [Double]
        let precipitation_probability: [Double]
        let precipitation: [Double]
        let weathercode: [Int]
        let windspeed_10m: [Double]
        let windgusts_10m: [Double]
        let visibility: [Double]
    }
    let hourly: Hourly
}

private extension Array {
    subscript(safe index: Int) -> Element? {
        indices.contains(index) ? self[index] : nil
    }
}

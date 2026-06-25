import Foundation

/// Abstraction over a weather data source so the app can start with a free, no-key provider
/// (OpenMeteoWeatherProvider) and later swap in Apple WeatherKit without touching call sites.
public protocol WeatherProvider: Sendable {
    func forecast(at coordinate: Coordinate, at date: Date) async throws -> WeatherSnapshot
}

public enum WeatherProviderError: Error, Sendable {
    case noData
    case invalidResponse
}

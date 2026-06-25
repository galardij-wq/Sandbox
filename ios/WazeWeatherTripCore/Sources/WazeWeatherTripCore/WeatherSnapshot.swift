import Foundation

/// A weather forecast for a single point in space and time along a trip.
public struct WeatherSnapshot: Codable, Hashable, Sendable {
    public let temperatureC: Double
    public let feelsLikeC: Double?
    public let condition: TripWeatherCondition
    /// 0...1
    public let precipitationChance: Double
    public let precipitationMm: Double?
    public let windSpeedKph: Double?
    public let windGustKph: Double?
    public let visibilityMeters: Double?

    public init(
        temperatureC: Double,
        feelsLikeC: Double? = nil,
        condition: TripWeatherCondition,
        precipitationChance: Double,
        precipitationMm: Double? = nil,
        windSpeedKph: Double? = nil,
        windGustKph: Double? = nil,
        visibilityMeters: Double? = nil
    ) {
        self.temperatureC = temperatureC
        self.feelsLikeC = feelsLikeC
        self.condition = condition
        self.precipitationChance = precipitationChance
        self.precipitationMm = precipitationMm
        self.windSpeedKph = windSpeedKph
        self.windGustKph = windGustKph
        self.visibilityMeters = visibilityMeters
    }

    public var isSevere: Bool { condition.isSevere }
}

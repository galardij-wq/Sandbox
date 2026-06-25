import Foundation
import WeatherKit
import CoreLocation
import WazeWeatherTripCore

/// Production weather adapter backed by Apple's WeatherKit framework.
///
/// To enable this, you need:
/// 1. An Apple Developer Program membership.
/// 2. The "WeatherKit" capability enabled for this app's bundle ID in the Apple Developer portal
///    (Certificates, Identifiers & Profiles > Identifiers > your App ID), and added in Xcode's
///    Signing & Capabilities tab.
/// 3. No separate key/token is needed for this client-side framework usage (that's only required
///    for server-to-server REST calls) — entitlement-based signing is enough.
///
/// NOTE: this file was written without access to live WeatherKit API docs, so double check the
/// `WeatherKit.WeatherCondition` case names below against Xcode's autocomplete before relying on
/// it — the `default: .unknown` fallback means a few mismatched names would degrade mapping
/// quality rather than fail to compile, but it's worth verifying against the current SDK.
struct AppleWeatherKitProvider: WeatherProvider {
    private let service = WeatherService.shared

    func forecast(at coordinate: Coordinate, at date: Date) async throws -> WeatherSnapshot {
        let location = CLLocation(latitude: coordinate.latitude, longitude: coordinate.longitude)
        let hourly = try await service.weather(for: location, including: .hourly)

        guard let closest = hourly.min(by: { abs($0.date.timeIntervalSince(date)) < abs($1.date.timeIntervalSince(date)) }) else {
            throw WeatherProviderError.noData
        }

        return WeatherSnapshot(
            temperatureC: closest.temperature.converted(to: .celsius).value,
            feelsLikeC: closest.apparentTemperature.converted(to: .celsius).value,
            condition: TripWeatherCondition(weatherKitCondition: closest.condition),
            precipitationChance: closest.precipitationChance,
            precipitationMm: closest.precipitationAmount.converted(to: .millimeters).value,
            windSpeedKph: closest.wind.speed.converted(to: .kilometersPerHour).value,
            windGustKph: closest.wind.gust?.converted(to: .kilometersPerHour).value,
            visibilityMeters: closest.visibility.converted(to: .meters).value
        )
    }
}

private extension TripWeatherCondition {
    /// Maps WeatherKit's own `WeatherCondition` enum onto this app's provider-agnostic condition type.
    init(weatherKitCondition condition: WeatherKit.WeatherCondition) {
        switch condition {
        case .clear:
            self = .clear
        case .mostlyClear:
            self = .mostlyClear
        case .cloudy, .mostlyCloudy, .partlyCloudy:
            self = .cloudy
        case .foggy, .haze, .smoky:
            self = .fog
        case .drizzle:
            self = .drizzle
        case .heavyRain:
            self = .heavyRain
        case .rain, .isolatedThunderstorms:
            self = .rain
        case .sleet, .freezingRain, .freezingDrizzle, .wintryMix:
            self = .sleet
        case .snow, .flurries, .blowingSnow:
            self = .snow
        case .heavySnow, .blizzard:
            self = .heavySnow
        case .thunderstorms, .scatteredThunderstorms:
            self = .thunderstorm
        case .strongStorms:
            self = .severeThunderstorm
        case .windy, .breezy:
            self = .windy
        default:
            self = .unknown
        }
    }
}

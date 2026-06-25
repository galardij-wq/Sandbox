import Foundation

/// Provider-agnostic weather condition. Named distinctly from Apple's own WeatherKit
/// `WeatherCondition` type so the two don't collide when both modules are imported
/// unqualified in the same file (see AppleWeatherKitProvider in the app target).
public enum TripWeatherCondition: String, Codable, Hashable, Sendable {
    case clear
    case mostlyClear
    case cloudy
    case fog
    case drizzle
    case rain
    case heavyRain
    case sleet
    case snow
    case heavySnow
    case thunderstorm
    case severeThunderstorm
    case windy
    case unknown

    /// Maps a WMO weather code (used by Open-Meteo and many other weather APIs) to a condition.
    public init(wmoCode: Int) {
        switch wmoCode {
        case 0: self = .clear
        case 1, 2: self = .mostlyClear
        case 3: self = .cloudy
        case 45, 48: self = .fog
        case 51, 53, 55, 56, 57: self = .drizzle
        case 61, 63, 80, 81: self = .rain
        case 65, 82: self = .heavyRain
        case 66, 67: self = .sleet
        case 71, 73, 85: self = .snow
        case 75, 86: self = .heavySnow
        case 95, 96: self = .thunderstorm
        case 99: self = .severeThunderstorm
        default: self = .unknown
        }
    }

    public var isSevere: Bool {
        switch self {
        case .severeThunderstorm, .thunderstorm, .heavySnow, .heavyRain:
            return true
        default:
            return false
        }
    }

    public var summary: String {
        switch self {
        case .clear: return "Clear"
        case .mostlyClear: return "Mostly clear"
        case .cloudy: return "Cloudy"
        case .fog: return "Fog"
        case .drizzle: return "Drizzle"
        case .rain: return "Rain"
        case .heavyRain: return "Heavy rain"
        case .sleet: return "Sleet"
        case .snow: return "Snow"
        case .heavySnow: return "Heavy snow"
        case .thunderstorm: return "Thunderstorms"
        case .severeThunderstorm: return "Severe thunderstorms"
        case .windy: return "Windy"
        case .unknown: return "Unknown"
        }
    }
}

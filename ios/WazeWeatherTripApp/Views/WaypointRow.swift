import SwiftUI
import WazeWeatherTripCore

struct WaypointRow: View {
    let waypoint: Waypoint
    let timeFormatter: DateFormatter

    var body: some View {
        HStack {
            VStack(alignment: .leading) {
                Text(timeFormatter.string(from: waypoint.arrivalTime))
                    .font(.headline)
                Text(distanceLabel)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            if let weather = waypoint.weather {
                VStack(alignment: .trailing) {
                    HStack {
                        Image(systemName: symbolName(for: weather.condition))
                            .foregroundStyle(weather.isSevere ? .red : .primary)
                        Text("\(Int(weather.temperatureC.rounded()))°C")
                    }
                    Text("\(Int((weather.precipitationChance * 100).rounded()))% precip")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .padding(.vertical, 4)
    }

    private var distanceLabel: String {
        String(format: "%.0f km", waypoint.distanceFromStartMeters / 1000)
    }

    private func symbolName(for condition: TripWeatherCondition) -> String {
        switch condition {
        case .clear, .mostlyClear: return "sun.max"
        case .cloudy: return "cloud"
        case .fog: return "cloud.fog"
        case .drizzle: return "cloud.drizzle"
        case .rain: return "cloud.rain"
        case .heavyRain: return "cloud.heavyrain"
        case .sleet: return "cloud.sleet"
        case .snow: return "cloud.snow"
        case .heavySnow: return "cloud.snow.fill"
        case .thunderstorm: return "cloud.bolt"
        case .severeThunderstorm: return "cloud.bolt.rain"
        case .windy: return "wind"
        case .unknown: return "questionmark.circle"
        }
    }
}

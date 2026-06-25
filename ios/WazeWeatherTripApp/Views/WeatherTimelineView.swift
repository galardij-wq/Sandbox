import SwiftUI
import WazeWeatherTripCore

struct WeatherTimelineView: View {
    let trip: Trip

    private static let timeFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.timeStyle = .short
        formatter.dateStyle = .none
        return formatter
    }()

    var body: some View {
        ForEach(trip.waypoints) { waypoint in
            WaypointRow(waypoint: waypoint, timeFormatter: Self.timeFormatter)
        }
    }
}

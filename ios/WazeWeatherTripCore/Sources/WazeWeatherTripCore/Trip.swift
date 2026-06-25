import Foundation

/// A planned trip: a departure time and a series of weather-annotated waypoints along the route.
public struct Trip: Codable, Sendable {
    public let departure: Date
    public let waypoints: [Waypoint]

    public init(departure: Date, waypoints: [Waypoint]) {
        self.departure = departure
        self.waypoints = waypoints
    }

    public var origin: Waypoint? { waypoints.first }
    public var destination: Waypoint? { waypoints.last }

    public var severeWeatherWaypoints: [Waypoint] {
        waypoints.filter { $0.weather?.isSevere == true }
    }

    /// The predicted weather at (or just before) a given point in time during the trip.
    public func weather(at date: Date) -> WeatherSnapshot? {
        waypoints.filter { $0.arrivalTime <= date }.last?.weather ?? waypoints.first?.weather
    }
}

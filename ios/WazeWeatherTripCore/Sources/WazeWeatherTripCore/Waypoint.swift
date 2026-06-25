import Foundation

/// A point along the trip at a specific predicted arrival time, optionally enriched with a weather forecast.
public struct Waypoint: Codable, Hashable, Sendable, Identifiable {
    public var id: String { "\(coordinate.latitude),\(coordinate.longitude),\(arrivalTime.timeIntervalSince1970)" }

    public let coordinate: Coordinate
    public let arrivalTime: Date
    public let distanceFromStartMeters: Double
    public let roadName: String?
    public var weather: WeatherSnapshot?

    public init(
        coordinate: Coordinate,
        arrivalTime: Date,
        distanceFromStartMeters: Double,
        roadName: String? = nil,
        weather: WeatherSnapshot? = nil
    ) {
        self.coordinate = coordinate
        self.arrivalTime = arrivalTime
        self.distanceFromStartMeters = distanceFromStartMeters
        self.roadName = roadName
        self.weather = weather
    }
}

import Foundation

/// A single point along a computed route, with its distance and estimated time offset from departure.
public struct RoutePoint: Codable, Hashable, Sendable {
    public let coordinate: Coordinate
    public let distanceFromStartMeters: Double
    public let etaOffsetSeconds: TimeInterval
    public let roadName: String?

    public init(
        coordinate: Coordinate,
        distanceFromStartMeters: Double,
        etaOffsetSeconds: TimeInterval,
        roadName: String? = nil
    ) {
        self.coordinate = coordinate
        self.distanceFromStartMeters = distanceFromStartMeters
        self.etaOffsetSeconds = etaOffsetSeconds
        self.roadName = roadName
    }
}

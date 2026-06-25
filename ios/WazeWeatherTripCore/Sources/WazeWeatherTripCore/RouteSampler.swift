import Foundation

/// Resamples the raw points of a computed route into evenly time-spaced waypoints, since the
/// weather API should only be queried a handful of times per trip rather than once per raw
/// polyline vertex.
public struct RouteSampler: Sendable {
    public init() {}

    public func sample(routePoints: [RoutePoint], interval: TimeInterval, departure: Date) -> [Waypoint] {
        guard let first = routePoints.first, let last = routePoints.last else { return [] }
        let totalDuration = last.etaOffsetSeconds

        guard totalDuration > 0, interval > 0 else {
            return [waypoint(from: first, departure: departure)]
        }

        var waypoints: [Waypoint] = []
        var offset: TimeInterval = 0
        while offset < totalDuration {
            if let point = interpolatedPoint(in: routePoints, atOffset: offset) {
                waypoints.append(waypoint(from: point, departure: departure))
            }
            offset += interval
        }

        // Always include the final destination point exactly, even if it doesn't land on an interval boundary.
        waypoints.append(waypoint(from: last, departure: departure))
        return waypoints
    }

    private func waypoint(from point: RoutePoint, departure: Date) -> Waypoint {
        Waypoint(
            coordinate: point.coordinate,
            arrivalTime: departure.addingTimeInterval(point.etaOffsetSeconds),
            distanceFromStartMeters: point.distanceFromStartMeters,
            roadName: point.roadName
        )
    }

    private func interpolatedPoint(in routePoints: [RoutePoint], atOffset offset: TimeInterval) -> RoutePoint? {
        guard let first = routePoints.first else { return nil }
        guard offset > first.etaOffsetSeconds else { return first }

        for index in 1..<routePoints.count {
            let previous = routePoints[index - 1]
            let current = routePoints[index]
            guard offset <= current.etaOffsetSeconds else { continue }

            let segmentDuration = current.etaOffsetSeconds - previous.etaOffsetSeconds
            let fraction = segmentDuration > 0 ? (offset - previous.etaOffsetSeconds) / segmentDuration : 0

            return RoutePoint(
                coordinate: Coordinate(
                    latitude: previous.coordinate.latitude + (current.coordinate.latitude - previous.coordinate.latitude) * fraction,
                    longitude: previous.coordinate.longitude + (current.coordinate.longitude - previous.coordinate.longitude) * fraction
                ),
                distanceFromStartMeters: previous.distanceFromStartMeters + (current.distanceFromStartMeters - previous.distanceFromStartMeters) * fraction,
                etaOffsetSeconds: offset,
                roadName: current.roadName
            )
        }
        return routePoints.last
    }
}

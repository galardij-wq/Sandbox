import Foundation
import MapKit
import WazeWeatherTripCore

enum RouteError: Error {
    case noRouteFound
}

/// Computes a driving route independently of Waze (Waze exposes no API for this) using MapKit,
/// then converts it into the portable RoutePoint type the Core package's weather planner consumes.
struct MapKitRouteProvider {
    func computeRoute(from origin: CLLocationCoordinate2D, to destination: CLLocationCoordinate2D) async throws -> [RoutePoint] {
        let request = MKDirections.Request()
        request.source = MKMapItem(placemark: MKPlacemark(coordinate: origin))
        request.destination = MKMapItem(placemark: MKPlacemark(coordinate: destination))
        request.transportType = .automobile
        request.requestsAlternateRoutes = false

        let directions = MKDirections(request: request)
        let response = try await directions.calculate()

        guard let route = response.routes.first else {
            throw RouteError.noRouteFound
        }
        return Self.routePoints(from: route)
    }

    static func routePoints(from route: MKRoute) -> [RoutePoint] {
        let polyline = route.polyline
        let pointCount = polyline.pointCount
        guard pointCount > 0 else { return [] }

        var coordinates = [CLLocationCoordinate2D](repeating: kCLLocationCoordinate2DInvalid, count: pointCount)
        polyline.getCoordinates(&coordinates, range: NSRange(location: 0, length: pointCount))

        var cumulativeDistance: Double = 0
        var points: [RoutePoint] = []
        points.reserveCapacity(pointCount)

        for (index, coordinate) in coordinates.enumerated() {
            if index > 0 {
                let previous = coordinates[index - 1]
                cumulativeDistance += CLLocation(latitude: previous.latitude, longitude: previous.longitude)
                    .distance(from: CLLocation(latitude: coordinate.latitude, longitude: coordinate.longitude))
            }

            // MapKit only exposes total route duration, not per-segment timing, so we approximate
            // time-at-point assuming a uniform average speed across the whole route.
            let fraction = route.distance > 0 ? cumulativeDistance / route.distance : 0
            let etaOffset = fraction * route.expectedTravelTime

            points.append(RoutePoint(
                coordinate: Coordinate(latitude: coordinate.latitude, longitude: coordinate.longitude),
                distanceFromStartMeters: cumulativeDistance,
                etaOffsetSeconds: etaOffset
            ))
        }
        return points
    }
}

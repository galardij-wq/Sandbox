import XCTest
@testable import WazeWeatherTripCore

final class RouteSamplerTests: XCTestCase {
    func testSampleInterpolatesEvenlySpacedWaypoints() {
        let departure = Date(timeIntervalSince1970: 0)
        let routePoints = [
            RoutePoint(coordinate: Coordinate(latitude: 0, longitude: 0), distanceFromStartMeters: 0, etaOffsetSeconds: 0),
            RoutePoint(coordinate: Coordinate(latitude: 1, longitude: 1), distanceFromStartMeters: 1000, etaOffsetSeconds: 600),
            RoutePoint(coordinate: Coordinate(latitude: 2, longitude: 2), distanceFromStartMeters: 2000, etaOffsetSeconds: 1200)
        ]

        let waypoints = RouteSampler().sample(routePoints: routePoints, interval: 300, departure: departure)

        XCTAssertEqual(waypoints.count, 5) // offsets 0, 300, 600, 900, plus exact endpoint 1200
        XCTAssertEqual(waypoints.first?.arrivalTime, departure)
        XCTAssertEqual(waypoints.last?.arrivalTime, departure.addingTimeInterval(1200))
        XCTAssertEqual(waypoints[1].coordinate.latitude, 0.5, accuracy: 0.0001)
        XCTAssertEqual(waypoints[1].coordinate.longitude, 0.5, accuracy: 0.0001)
    }

    func testSingleRoutePointReturnsOneWaypoint() {
        let departure = Date()
        let routePoints = [RoutePoint(coordinate: Coordinate(latitude: 10, longitude: 10), distanceFromStartMeters: 0, etaOffsetSeconds: 0)]

        let waypoints = RouteSampler().sample(routePoints: routePoints, interval: 300, departure: departure)

        XCTAssertEqual(waypoints.count, 1)
        XCTAssertEqual(waypoints.first?.arrivalTime, departure)
    }

    func testEmptyRouteReturnsNoWaypoints() {
        let waypoints = RouteSampler().sample(routePoints: [], interval: 300, departure: Date())
        XCTAssertTrue(waypoints.isEmpty)
    }
}

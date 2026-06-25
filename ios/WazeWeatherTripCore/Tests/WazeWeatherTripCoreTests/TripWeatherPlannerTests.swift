import XCTest
@testable import WazeWeatherTripCore

private struct FakeWeatherProvider: WeatherProvider {
    let snapshot: WeatherSnapshot
    func forecast(at coordinate: Coordinate, at date: Date) async throws -> WeatherSnapshot {
        snapshot
    }
}

private struct FailingWeatherProvider: WeatherProvider {
    struct Failure: Error {}
    func forecast(at coordinate: Coordinate, at date: Date) async throws -> WeatherSnapshot {
        throw Failure()
    }
}

final class TripWeatherPlannerTests: XCTestCase {
    func testPlanAttachesWeatherToEveryWaypoint() async throws {
        let snapshot = WeatherSnapshot(temperatureC: 21, condition: .clear, precipitationChance: 0.1)
        let planner = TripWeatherPlanner(weatherProvider: FakeWeatherProvider(snapshot: snapshot))

        let routePoints = [
            RoutePoint(coordinate: Coordinate(latitude: 0, longitude: 0), distanceFromStartMeters: 0, etaOffsetSeconds: 0),
            RoutePoint(coordinate: Coordinate(latitude: 1, longitude: 1), distanceFromStartMeters: 1000, etaOffsetSeconds: 3600)
        ]

        let trip = try await planner.plan(routePoints: routePoints, departure: Date(), interval: 900)

        XCTAssertEqual(trip.waypoints.count, 5) // 0, 900, 1800, 2700, plus exact endpoint 3600
        XCTAssertTrue(trip.waypoints.allSatisfy { $0.weather == snapshot })
        XCTAssertTrue(trip.severeWeatherWaypoints.isEmpty)
    }

    func testPlanPropagatesProviderErrors() async {
        let planner = TripWeatherPlanner(weatherProvider: FailingWeatherProvider())
        let routePoints = [
            RoutePoint(coordinate: Coordinate(latitude: 0, longitude: 0), distanceFromStartMeters: 0, etaOffsetSeconds: 0),
            RoutePoint(coordinate: Coordinate(latitude: 1, longitude: 1), distanceFromStartMeters: 500, etaOffsetSeconds: 600)
        ]

        do {
            _ = try await planner.plan(routePoints: routePoints, departure: Date(), interval: 300)
            XCTFail("Expected an error to be thrown")
        } catch is FailingWeatherProvider.Failure {
            // expected
        }
    }
}

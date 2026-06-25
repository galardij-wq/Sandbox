import Foundation

/// Orchestrates turning a raw computed route into a Trip whose waypoints are each annotated
/// with the weather forecast for the time the traveler is expected to be there.
public struct TripWeatherPlanner: Sendable {
    private let weatherProvider: WeatherProvider
    private let sampler: RouteSampler
    private let maxConcurrentLookups: Int

    public init(weatherProvider: WeatherProvider, sampler: RouteSampler = RouteSampler(), maxConcurrentLookups: Int = 4) {
        self.weatherProvider = weatherProvider
        self.sampler = sampler
        self.maxConcurrentLookups = max(1, maxConcurrentLookups)
    }

    public func plan(routePoints: [RoutePoint], departure: Date, interval: TimeInterval = 30 * 60) async throws -> Trip {
        let waypoints = sampler.sample(routePoints: routePoints, interval: interval, departure: departure)
        let withWeather = try await attachWeather(to: waypoints)
        return Trip(departure: departure, waypoints: withWeather)
    }

    private func attachWeather(to waypoints: [Waypoint]) async throws -> [Waypoint] {
        guard !waypoints.isEmpty else { return [] }

        return try await withThrowingTaskGroup(of: (Int, WeatherSnapshot).self) { group in
            var results = waypoints
            var nextIndex = 0

            func scheduleNext() {
                guard nextIndex < waypoints.count else { return }
                let index = nextIndex
                let waypoint = waypoints[index]
                nextIndex += 1
                group.addTask {
                    let snapshot = try await self.weatherProvider.forecast(at: waypoint.coordinate, at: waypoint.arrivalTime)
                    return (index, snapshot)
                }
            }

            for _ in 0..<min(maxConcurrentLookups, waypoints.count) {
                scheduleNext()
            }

            while let (index, snapshot) = try await group.next() {
                results[index].weather = snapshot
                scheduleNext()
            }

            return results
        }
    }
}

import Foundation
import CoreLocation
import WazeWeatherTripCore
#if canImport(UIKit)
import UIKit
#endif

enum GeocodingError: LocalizedError {
    case notFound
    var errorDescription: String? { "Couldn't find that destination. Try a more specific address." }
}

@MainActor
final class TripPlannerViewModel: ObservableObject {
    @Published var destinationQuery: String = ""
    @Published var departure: Date = Date()
    @Published var isLoading = false
    @Published var errorMessage: String?
    @Published var trip: Trip?

    private let locationManager: LocationManager
    private let routeProvider = MapKitRouteProvider()
    private let weatherPlanner: TripWeatherPlanner

    /// Defaults to the free, no-key Open-Meteo provider. Swap in `AppleWeatherKitProvider()`
    /// once the WeatherKit capability is set up (see Services/AppleWeatherKitProvider.swift).
    init(locationManager: LocationManager, weatherProvider: WeatherProvider = OpenMeteoWeatherProvider()) {
        self.locationManager = locationManager
        self.weatherPlanner = TripWeatherPlanner(weatherProvider: weatherProvider)
    }

    func planTrip() async {
        errorMessage = nil
        isLoading = true
        defer { isLoading = false }

        do {
            let origin = try await locationManager.requestCurrentLocation()
            let destination = try await geocode(destinationQuery)
            let routePoints = try await routeProvider.computeRoute(from: origin, to: destination)
            trip = try await weatherPlanner.plan(routePoints: routePoints, departure: departure)
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    /// Opens the real Waze app for live turn-by-turn navigation to the planned destination.
    /// Waze always begins navigating from the device's current location; it has no concept of
    /// a custom origin, so this only carries the destination across.
    func startInWaze() {
        guard let destination = trip?.destination else { return }
        let url = WazeDeepLink.navigationURL(to: destination.coordinate)
        #if canImport(UIKit)
        UIApplication.shared.open(url, options: [:]) { success in
            if !success {
                UIApplication.shared.open(WazeDeepLink.appStoreURL)
            }
        }
        #endif
    }

    private func geocode(_ query: String) async throws -> CLLocationCoordinate2D {
        let placemarks = try await CLGeocoder().geocodeAddressString(query)
        guard let coordinate = placemarks.first?.location?.coordinate else {
            throw GeocodingError.notFound
        }
        return coordinate
    }
}

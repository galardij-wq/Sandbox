import SwiftUI
import MapKit
import WazeWeatherTripCore

struct TripMapView: View {
    let trip: Trip
    @State private var cameraPosition: MapCameraPosition = .automatic

    var body: some View {
        Map(position: $cameraPosition) {
            MapPolyline(coordinates: trip.waypoints.map {
                CLLocationCoordinate2D(latitude: $0.coordinate.latitude, longitude: $0.coordinate.longitude)
            })
            .stroke(.blue, lineWidth: 4)

            ForEach(trip.waypoints) { waypoint in
                Marker(
                    waypoint.weather?.condition.summary ?? "",
                    systemImage: waypoint.weather?.isSevere == true ? "exclamationmark.triangle.fill" : "circle.fill",
                    coordinate: CLLocationCoordinate2D(latitude: waypoint.coordinate.latitude, longitude: waypoint.coordinate.longitude)
                )
                .tint(waypoint.weather?.isSevere == true ? .red : .blue)
            }
        }
    }
}

import Foundation

/// Builds Waze deep links using Waze's documented "Universal Link" scheme.
///
/// Waze has no public API for reading or injecting live route/trip data, so this is the only
/// supported integration point: it opens the real Waze app for actual turn-by-turn navigation.
/// Note that Waze always starts navigation from the device's actual current location — there is
/// no way to pass a custom origin into Waze itself. This app's own route + weather preview is
/// computed independently (see RouteSampler/TripWeatherPlanner) and is not read back from Waze.
public enum WazeDeepLink {
    public static let appStoreID = "323229106"

    public static func navigationURL(to coordinate: Coordinate) -> URL {
        var components = URLComponents()
        components.scheme = "https"
        components.host = "waze.com"
        components.path = "/ul"
        components.queryItems = [
            URLQueryItem(name: "ll", value: "\(coordinate.latitude),\(coordinate.longitude)"),
            URLQueryItem(name: "navigate", value: "yes")
        ]
        // Force-unwrap is safe: the components set above always form a valid URL.
        return components.url!
    }

    public static var appStoreURL: URL {
        URL(string: "https://apps.apple.com/app/id\(appStoreID)")!
    }
}

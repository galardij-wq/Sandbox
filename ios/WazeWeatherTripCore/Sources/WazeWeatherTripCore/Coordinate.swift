import Foundation

/// A latitude/longitude pair with no dependency on CoreLocation, so this module has
/// no Apple-only imports and stays testable with plain `swift test`.
public struct Coordinate: Codable, Hashable, Sendable {
    public let latitude: Double
    public let longitude: Double

    public init(latitude: Double, longitude: Double) {
        self.latitude = latitude
        self.longitude = longitude
    }
}

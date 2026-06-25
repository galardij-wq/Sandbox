import XCTest
@testable import WazeWeatherTripCore

final class WazeDeepLinkTests: XCTestCase {
    func testNavigationURLEncodesCoordinate() {
        let url = WazeDeepLink.navigationURL(to: Coordinate(latitude: 37.7749, longitude: -122.4194))

        XCTAssertEqual(url.scheme, "https")
        XCTAssertEqual(url.host, "waze.com")
        XCTAssertEqual(url.path, "/ul")
        XCTAssertTrue(url.absoluteString.contains("ll=37.7749,-122.4194"))
        XCTAssertTrue(url.absoluteString.contains("navigate=yes"))
    }

    func testAppStoreURLIsWellFormed() {
        XCTAssertEqual(WazeDeepLink.appStoreURL.absoluteString, "https://apps.apple.com/app/id323229106")
    }
}

import XCTest
@testable import WazeWeatherTripCore

final class OpenMeteoWeatherProviderTests: XCTestCase {
    func testRequestURLIncludesCoordinatesAndHourlyFields() throws {
        let provider = OpenMeteoWeatherProvider()
        let url = try provider.requestURL(for: Coordinate(latitude: 37.7749, longitude: -122.4194))
        let urlString = url.absoluteString

        XCTAssertTrue(urlString.contains("latitude=37.7749"))
        XCTAssertTrue(urlString.contains("longitude=-122.4194"))
        XCTAssertTrue(urlString.contains("weathercode"))
    }

    func testSnapshotPicksClosestHourAndMapsCondition() throws {
        let payload = OpenMeteoResponse(hourly: .init(
            time: ["2026-06-25T12:00", "2026-06-25T13:00", "2026-06-25T14:00"],
            temperature_2m: [20, 22, 25],
            apparent_temperature: [19, 21, 24],
            precipitation_probability: [10, 80, 90],
            precipitation: [0, 2.4, 5.0],
            weathercode: [1, 61, 95],
            windspeed_10m: [10, 15, 30],
            windgusts_10m: [15, 20, 45],
            visibility: [10000, 8000, 4000]
        ))

        let target = try date("2026-06-25T13:10")
        let snapshot = try OpenMeteoWeatherProvider.snapshot(closestTo: target, in: payload)

        XCTAssertEqual(snapshot.temperatureC, 22)
        XCTAssertEqual(snapshot.condition, .rain)
        XCTAssertEqual(snapshot.precipitationChance, 0.8, accuracy: 0.0001)
        XCTAssertEqual(snapshot.windSpeedKph, 15)
    }

    func testForecastDecodesNetworkResponse() async throws {
        let session = URLProtocolStub.makeSession()
        URLProtocolStub.responseData = """
        {"hourly": {"time": ["2026-06-25T12:00"], "temperature_2m": [18], "apparent_temperature": [17], \
        "precipitation_probability": [5], "precipitation": [0], "weathercode": [0], "windspeed_10m": [8], \
        "windgusts_10m": [12], "visibility": [15000]}}
        """.data(using: .utf8)
        URLProtocolStub.statusCode = 200

        let provider = OpenMeteoWeatherProvider(session: session)
        let snapshot = try await provider.forecast(at: Coordinate(latitude: 0, longitude: 0), at: try date("2026-06-25T12:00"))

        XCTAssertEqual(snapshot.temperatureC, 18)
        XCTAssertEqual(snapshot.condition, .clear)
    }

    private func date(_ string: String) throws -> Date {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd'T'HH:mm"
        formatter.timeZone = TimeZone(identifier: "UTC")
        formatter.locale = Locale(identifier: "en_US_POSIX")
        guard let date = formatter.date(from: string) else {
            throw TestError.invalidDate
        }
        return date
    }

    private enum TestError: Error { case invalidDate }
}

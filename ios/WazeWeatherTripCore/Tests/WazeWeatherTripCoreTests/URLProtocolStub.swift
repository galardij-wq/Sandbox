import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif

/// Intercepts URLSession requests in tests so OpenMeteoWeatherProvider can be exercised
/// end-to-end (request building + JSON decoding) without making a real network call.
final class URLProtocolStub: URLProtocol {
    static var responseData: Data?
    static var statusCode: Int = 200

    static func makeSession() -> URLSession {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [URLProtocolStub.self]
        return URLSession(configuration: configuration)
    }

    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }

    override func startLoading() {
        if let url = request.url, let response = HTTPURLResponse(url: url, statusCode: Self.statusCode, httpVersion: nil, headerFields: nil) {
            client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
        }
        if let data = Self.responseData {
            client?.urlProtocol(self, didLoad: data)
        }
        client?.urlProtocolDidFinishLoading(self)
    }

    override func stopLoading() {}
}

import XCTest
@testable import StudyBuddy

final class Unit_API_Success_Test1: XCTestCase {
    func test_fetchMelbourneTemp_success() async throws {
        MockURLProtocol.handler = { request in
            let resp = HTTPURLResponse(url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
            let data = #"{"hourly":{"temperature_2m":[22.5,21.3]}}"#.data(using: .utf8)!
            return (resp, data)
        }

        let session = makeMockSession()
        let result = try await PublicAPIService.fetchMelbourneTemp(session: session)
        XCTAssertEqual(result, 22.5)
    }
}

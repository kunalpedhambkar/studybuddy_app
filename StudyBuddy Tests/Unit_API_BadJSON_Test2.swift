import XCTest
@testable import StudyBuddy

final class Unit_API_BadJSON_Test2: XCTestCase {
    func test_fetchMelbourneTemp_badJSON_shouldThrow() async {
        MockURLProtocol.handler = { req in
            let resp = HTTPURLResponse(url: req.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
            return (resp, Data("{}".utf8))
        }

        let session = makeMockSession()
        do {
            _ = try await PublicAPIService.fetchMelbourneTemp(session: session)
            XCTFail("Expected decoding error but got success")
        } catch {
            XCTAssertTrue(error is DecodingError)
        }
    }
}

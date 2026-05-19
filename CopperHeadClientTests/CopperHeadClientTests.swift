import XCTest
@testable import CopperHeadClient

final class CopperHeadClientTests: XCTestCase {
    func testPlayerURLAddsMissingWebSocketPath() throws {
        let url = try CopperHeadURLBuilder.playerWebSocketURL(from: "ws://localhost:8765")

        XCTAssertEqual(url.absoluteString, "ws://localhost:8765/ws/")
    }

    func testPlayerURLKeepsExistingWebSocketPathAndTrailingSlash() throws {
        let url = try CopperHeadURLBuilder.playerWebSocketURL(from: "wss://example.com/ws")

        XCTAssertEqual(url.absoluteString, "wss://example.com/ws/")
    }

    func testObserverURLUsesObserveEndpoint() throws {
        let url = try CopperHeadURLBuilder.observerWebSocketURL(from: "wss://example.com/ws/", roomID: "arena-1")

        XCTAssertEqual(url.absoluteString, "wss://example.com/ws/observe?room=arena-1")
    }

    func testHTTPBaseURLConvertsWebSocketScheme() throws {
        let url = try CopperHeadURLBuilder.httpBaseURL(fromWebSocketURL: "wss://example.com/ws/")

        XCTAssertEqual(url.absoluteString, "https://example.com")
    }
}

import XCTest
@testable import StudyBuddy

enum SwipeDecision {
    case like, pass, none
}

struct SwipeLogic {
    static func decide(from offset: CGFloat, duration: Double) -> SwipeDecision {
        if abs(offset) < 30 || duration < 0.1 { return .none }
        if offset > 50 { return .like }
        if offset < -50 { return .pass }
        return .none
    }
}

final class Unit_SwipeDecision_Test6: XCTestCase {
    func test_swipeDecision_logic_behaves_correctly() {
        XCTAssertEqual(SwipeLogic.decide(from: 80, duration: 0.3), .like)
        XCTAssertEqual(SwipeLogic.decide(from: -70, duration: 0.4), .pass)
        XCTAssertEqual(SwipeLogic.decide(from: 10, duration: 0.5), .none)
        XCTAssertEqual(SwipeLogic.decide(from: 100, duration: 0.05), .none)
    }
}

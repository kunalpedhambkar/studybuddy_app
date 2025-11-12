import XCTest
@testable import StudyBuddy

struct T9Clock {
    var now: () -> Date
}

struct T9RateLimiter {
    let interval: TimeInterval
    var lastAllowed: Date?
    var clock: T9Clock = .init(now: Date.init)
    
    mutating func shouldAllow() -> Bool {
        let current = clock.now()
        guard let last = lastAllowed else { lastAllowed = current; return true }
        if current.timeIntervalSince(last) >= interval {
            lastAllowed = current
            return true
        }
        return false
    }
}

final class Unit_RateLimiter_Test9: XCTestCase {
    func test_rateLimiter_blocks_until_interval_passes() {
        var t = Date(timeIntervalSince1970: 1_700_000_000)
        var limiter = T9RateLimiter(interval: 2.0, lastAllowed: nil, clock: .init(now: { t }))
        
        XCTAssertTrue(limiter.shouldAllow())   // first call always allowed
        
        XCTAssertFalse(limiter.shouldAllow())  // same time, blocked
        
        t.addTimeInterval(1.0)
        XCTAssertFalse(limiter.shouldAllow())  // +1s < 2s, still blocked
        
        t.addTimeInterval(1.1)
        XCTAssertTrue(limiter.shouldAllow())   // +2.1s >= 2s, allowed
    }
}

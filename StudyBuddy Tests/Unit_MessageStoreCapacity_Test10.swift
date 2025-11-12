import XCTest
@testable import StudyBuddy

struct T10Message: Equatable {
    let id = UUID()
    let text: String
    let ts: Date
}

final class T10MessageStore {
    private(set) var messages: [T10Message] = []
    let capacity: Int
    
    init(capacity: Int = 50) { self.capacity = capacity }
    
    func append(_ text: String, at date: Date) {
        messages.append(.init(text: text, ts: date))
        if messages.count > capacity {
            messages.removeFirst(messages.count - capacity)
        }
    }
}

final class Unit_MessageStoreCapacity_Test10: XCTestCase {
    func test_store_keeps_last_N_messages_in_order() {
        let store = T10MessageStore(capacity: 50)
        var t = Date(timeIntervalSince1970: 1_700_000_000)
        
        for i in 0..<75 {
            store.append("m\(i)", at: t)
            t.addTimeInterval(1)
        }
        
        XCTAssertEqual(store.messages.count, 50)
        XCTAssertEqual(store.messages.first?.text, "m25")
        XCTAssertEqual(store.messages.last?.text,  "m74")
        
        // order must be ascending by timestamp
        let times = store.messages.map(\.ts)
        XCTAssertEqual(times, times.sorted())
    }
}

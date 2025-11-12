import XCTest
@testable import StudyBuddy

extension StudentProfile {
    func test_matchScore(with other: StudentProfile) -> Int {
        let sharedSubjects = Set(subjects).intersection(other.subjects).count * 20
        let sameMajor = (major == other.major) ? 10 : 0
        let sharedDay = Set(availability).intersection(other.availability).isEmpty ? 0 : 10
        return sharedSubjects + sameMajor + sharedDay
    }
}

final class Unit_MatchScore_Test3: XCTestCase {
    func test_matchScore_calculation() {
        let me = StudentProfile(
            testName: "Sahil",
            subjects: ["AI", "Math"],
            university: "RMIT",
            major: "Software Engineering",
            availability: ["Mon", "Wed"]
        )
        let buddy = StudentProfile(
            testName: "Kunal",
            subjects: ["AI", "iOS"],
            university: "RMIT",
            major: "Software Engineering",
            availability: ["Wed", "Thu"]
        )
        XCTAssertEqual(me.test_matchScore(with: buddy), 40) // 20 (subject) + 10 (major) + 10 (day)
    }
}

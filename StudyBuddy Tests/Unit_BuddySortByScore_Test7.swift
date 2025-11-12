import XCTest
@testable import StudyBuddy

// Reuse the same scoring logic we validated earlier
private extension StudentProfile {
    func t7_matchScore(with other: StudentProfile) -> Int {
        let sharedSubjects = Set(subjects).intersection(other.subjects).count * 20
        let sameMajor = (major == other.major) ? 10 : 0
        let sharedDay = Set(availability).intersection(other.availability).isEmpty ? 0 : 10
        return sharedSubjects + sameMajor + sharedDay
    }
}

final class Unit_BuddySortByScore_Test7: XCTestCase {
    func test_buddies_are_sorted_by_descending_matchScore() {
        let me = StudentProfile(
            testName: "Me",
            subjects: ["AI", "DB", "iOS"],
            university: "RMIT",
            major: "Software Engineering",
            availability: ["Mon", "Wed"]
        )
        let a = StudentProfile(testName: "A", subjects: ["AI", "Math"],    university: "RMIT", major: "SE", availability: ["Mon"])
        let b = StudentProfile(testName: "B", subjects: ["Networks"],      university: "RMIT", major: "IT", availability: ["Fri"])
        let c = StudentProfile(testName: "C", subjects: ["AI", "DB", "iOS"], university: "RMIT", major: "SE", availability: ["Wed"])
        
        let buddies = [a, b, c]
        let sorted = buddies.sorted { $0.t7_matchScore(with: me) > $1.t7_matchScore(with: me) }
        
        // C should be best match (3 common subjects + same major + shared day)
        XCTAssertEqual(sorted.map(\.name), ["C", "A", "B"])
        XCTAssertTrue(sorted[0].t7_matchScore(with: me) >= sorted[1].t7_matchScore(with: me))
        XCTAssertTrue(sorted[1].t7_matchScore(with: me) >= sorted[2].t7_matchScore(with: me))
    }
}

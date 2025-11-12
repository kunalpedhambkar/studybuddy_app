import XCTest
@testable import StudyBuddy

final class Unit_SearchFilter_Test4: XCTestCase {
    func test_search_is_caseInsensitive_and_returnsAll_onBlank() {
        let profiles = [
            StudentProfile(testName: "Ava", subjects: ["Math"], university: "RMIT", major: "AI", availability: ["Mon"]),
            StudentProfile(testName: "Ben", subjects: ["iOS"], university: "RMIT", major: "SE", availability: ["Tue"]),
            StudentProfile(testName: "Cara", subjects: ["DB"], university: "RMIT", major: "IT", availability: ["Fri"])
        ]

        func filter(_ query: String) -> [String] {
            let n = query.lowercased().trimmingCharacters(in: .whitespaces)
            guard !n.isEmpty else { return profiles.map(\.name) }
            return profiles.filter {
                $0.name.lowercased().contains(n) || $0.subjects.contains(where: { $0.lowercased().contains(n) })
            }.map(\.name)
        }

        XCTAssertEqual(filter("ben"), ["Ben"])
        XCTAssertEqual(filter("ios"), ["Ben"])
        XCTAssertEqual(Set(filter(" ")), Set(["Ava", "Ben", "Cara"]))
    }
}

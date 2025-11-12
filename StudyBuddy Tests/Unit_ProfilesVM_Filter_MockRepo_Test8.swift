import XCTest
@testable import StudyBuddy

// MARK: - Protocol & Mock
protocol T8ProfilesRepository {
    func fetch() async throws -> [StudentProfile]
}

final class T8MockProfilesRepository: T8ProfilesRepository {
    let data: [StudentProfile]
    init(data: [StudentProfile]) { self.data = data }
    func fetch() async throws -> [StudentProfile] { data }
}

// MARK: - Minimal VM under test
@MainActor
final class T8ProfilesViewModel: ObservableObject {
    @Published private(set) var all: [StudentProfile] = []
    @Published private(set) var filtered: [StudentProfile] = []
    private let repo: T8ProfilesRepository
    
    init(repo: T8ProfilesRepository) { self.repo = repo }
    
    func load() async {
        all = (try? await repo.fetch()) ?? []
        filtered = all
    }
    
    func applyFilter(_ q: String) {
        let n = q.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !n.isEmpty else { filtered = all; return }
        filtered = all.filter {
            $0.name.lowercased().contains(n) ||
            $0.subjects.contains(where: { $0.lowercased().contains(n) })
        }
    }
}

@MainActor
final class Unit_ProfilesVM_Filter_MockRepo_Test8: XCTestCase {
    func test_load_then_filter_by_subject_or_name_caseInsensitive() async {
        let repo = T8MockProfilesRepository(data: [
            StudentProfile(testName: "Ava",  subjects: ["Math"], university: "RMIT", major: "SE", availability: ["Mon"]),
            StudentProfile(testName: "Ben",  subjects: ["iOS"],  university: "RMIT", major: "SE", availability: ["Tue"]),
            StudentProfile(testName: "Cara", subjects: ["DB"],   university: "RMIT", major: "IT", availability: ["Fri"])
        ])
        let vm = T8ProfilesViewModel(repo: repo)
        await vm.load()
        
        XCTAssertEqual(vm.all.count, 3)
        XCTAssertEqual(vm.filtered.count, 3)
        
        vm.applyFilter("ios")
        XCTAssertEqual(vm.filtered.map(\.name), ["Ben"])
        
        vm.applyFilter("a") // matches 'Ava' & 'Cara' by name
        XCTAssertEqual(Set(vm.filtered.map(\.name)), Set(["Ava","Cara"]))
        
        vm.applyFilter("  ") // blank => all
        XCTAssertEqual(vm.filtered.count, 3)
    }
}

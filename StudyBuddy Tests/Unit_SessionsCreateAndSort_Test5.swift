import XCTest
@testable import StudyBuddy

struct T5StudySession: Equatable {
    let id: UUID
    let title: String
    let start: Date
}

protocol T5SessionsRepo {
    func add(_ s: T5StudySession) async throws
    func loadAll() async throws -> [T5StudySession]
}

final class T5MockSessionsRepo: T5SessionsRepo {
    private var storage: [T5StudySession] = []
    func add(_ s: T5StudySession) async throws { storage.append(s) }
    func loadAll() async throws -> [T5StudySession] { storage }
}

@MainActor
final class T5SessionsViewModel {
    private let repo: T5SessionsRepo
    @Published private(set) var sessions: [T5StudySession] = []

    init(repo: T5SessionsRepo) { self.repo = repo }

    func create(title: String, start: Date) async {
        try? await repo.add(.init(id: UUID(), title: title, start: start))
        let all = try? await repo.loadAll()
        sessions = (all ?? []).sorted { $0.start < $1.start }
    }
}

@MainActor
final class Unit_SessionsCreateAndSort_Test5: XCTestCase {
    func test_sessions_are_sorted_after_create() async {
        let repo = T5MockSessionsRepo()
        let vm = T5SessionsViewModel(repo: repo)
        await vm.create(title: "Later", start: Date().addingTimeInterval(3600))
        await vm.create(title: "Soon",  start: Date().addingTimeInterval(100))
        XCTAssertEqual(vm.sessions.map(\.title), ["Soon", "Later"])
    }
}

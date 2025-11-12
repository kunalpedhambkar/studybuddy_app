//  This ViewModel handles fetching and filtering student profiles for the “Find Buddies” feature using Firestore data.
//

import Foundation

@MainActor
final class BuddiesViewModel: ObservableObject {
    // Firestore service dependency to fetch student profiles
    private let service: FirestoreService

    // Search query string entered by the user
    @Published var query: String = ""
    // Set of selected subjects used to filter profiles
    @Published var selectedSubjects: Set<String> = []

    // Cached list of all fetched student profiles
    @Published private(set) var allProfiles: [StudentProfile] = []
    // Filtered list of profiles matching the current query and subjects
    @Published var results: [StudentProfile] = []

    // Indicates if data is currently being loaded from Firestore
    @Published var isLoading: Bool = false
    // Stores error messages to display in the UI if fetching fails
    @Published var errorMessage: String? = nil

    init(service: FirestoreService = FirestoreService()) {
        self.service = service
    }

    // Fetches student profiles from Firestore once and applies current filters
    func load() async {
        guard !isLoading else { return }
        isLoading = true
        defer { isLoading = false }
        do {
            let profiles = try await service.fetchProfiles()
            self.allProfiles = profiles
            applyFilter()
        } catch {
            self.errorMessage = error.localizedDescription
            self.results = []
        }
    }

    // Filters the cached profiles locally based on the current query and selected subjects
    func search() {
        applyFilter()
    }

    // Toggles the presence of a subject in the selectedSubjects set and reapplies filters
    func toggleSubject(_ s: String) {
        if selectedSubjects.contains(s) {
            selectedSubjects.remove(s)
        } else {
            selectedSubjects.insert(s)
        }
        applyFilter()
    }

    // MARK: - Filtering
    // Filters allProfiles based on the query text and selected subjects, updating results
    private func applyFilter() {
        let q = query.lowercased().trimmingCharacters(in: .whitespacesAndNewlines)
        results = allProfiles.filter { p in
            let matchesQuery = q.isEmpty ||
                p.name.lowercased().contains(q) ||
                p.major.lowercased().contains(q) ||
                p.university.lowercased().contains(q)

            let matchesSubjects = selectedSubjects.isEmpty ||
                !selectedSubjects.intersection(Set(p.subjects)).isEmpty

            return matchesQuery && matchesSubjects
        }
    }
}

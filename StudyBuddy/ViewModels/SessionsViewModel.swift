//  ViewModel managing fetching and displaying upcoming study sessions from Firestore.

import Foundation

@MainActor
final class SessionsViewModel: ObservableObject {
    // Firestore service for fetching sessions
    private let service = FirestoreService()
    
    // Array holding upcoming study sessions to be displayed in the UI
    @Published var upcoming: [StudySession] = []
    
    // Boolean indicating whether a fetch operation is currently in progress
    @Published var isLoading: Bool = false
    
    // Optional string holding error messages to display in the UI if fetch fails
    @Published var errorMessage: String? = nil

    // Initializer
    init() {}

    // Loads upcoming study sessions asynchronously
    func load() async {
        // Prevent duplicate fetches if already loading
        guard !isLoading else { return }
        
        // Set loading state to true before starting fetch
        isLoading = true
        
        // Ensure loading state is reset to false when function exits
        defer { isLoading = false }

        do {
            // Attempt to fetch sessions from Firestore service
            let sessions = try await service.fetchSessions()
            
            // On success, update the upcoming sessions array
            self.upcoming = sessions
        } catch {
            // On failure, capture and store the error message for UI display
            self.errorMessage = error.localizedDescription
            
            // Print error details for debugging
            print("⚠️ Firestore fetch sessions failed:", error.localizedDescription)
        }
    }
}

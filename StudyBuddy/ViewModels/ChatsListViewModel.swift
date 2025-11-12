// ViewModel managing the chat list, listening for thread updates, and creating or opening chat threads.

import Foundation
import FirebaseAuth
import FirebaseFirestore

final class ChatsListViewModel: ObservableObject {
    @Published var threads: [ThreadRow] = [] // Holds the list of chat threads to display
    private var listener: ListenerRegistration? // Firestore listener for thread updates
    private let repo = ChatRepository() // Repository handling chat data operations

    // Starts listening to Firestore for chat thread updates for the current user
    func start() {
        guard let uid = Auth.auth().currentUser?.uid else { return }
        listener?.remove()
        listener = repo.listenThreads(for: uid) { [weak self] rows in
            DispatchQueue.main.async { self?.threads = rows }
        }
    }

    // Removes the Firestore listener when no longer needed
    func stop() {
        listener?.remove()
        listener = nil
    }

    // Retrieves or creates a new chat thread between the current user and a peer
    func openOrCreateThread(with peerUid: String,
                            peerName: String,
                            peerAvatarURL: String?) async -> String? {
        guard let me = Auth.auth().currentUser?.uid else { return nil }
        do {
            return try await repo.ensureThread(currentUid: me,
                                               peerUid: peerUid,
                                               peerName: peerName,
                                               peerAvatarURL: peerAvatarURL)
        } catch {
            print("ensureThread error: \(error.localizedDescription)")
            return nil
        }
    }
}

// This file provides functions for managing chat threads between users using Firebase Firestore.

import FirebaseAuth
import FirebaseFirestore

enum ThreadService {
    /// Returns a consistent and unique thread ID for two users by sorting their UIDs.
    /// - Parameters:
    ///   - uidA: The first user's UID.
    ///   - uidB: The second user's UID.
    /// - Returns: A unique thread ID string.
    static func threadId(for uidA: String, uidB: String) -> String {
        let pair = [uidA, uidB].sorted()
        return "\(pair[0])_\(pair[1])"
    }

    /// Creates a new thread document in Firestore if it doesn’t exist and returns the thread ID.
    /// - Parameter peerUid: The UID of the other user in the thread.
    /// - Throws: An error if the current user is not authenticated or Firestore operations fail.
    /// - Returns: The thread ID string.
    static func ensureThread(with peerUid: String) async throws -> String {
        guard let me = Auth.auth().currentUser?.uid else { throw NSError(domain: "auth", code: 401) }
        let tid = threadId(for: me, uidB: peerUid)
        let db = Firestore.firestore()
        let doc = db.collection("threads").document(tid) // Reference to the thread document in Firestore

        // Set thread data with merge to create or update the document atomically
        try await doc.setData([
            "memberUids": [me, peerUid], // Array of thread member UIDs
            "lastMessage": "",            // Placeholder for last message
            "lastSenderId": "",           // Placeholder for last sender UID
            "updatedAt": FieldValue.serverTimestamp() // Server timestamp for last update
        ], merge: true)

        return tid
    }
}

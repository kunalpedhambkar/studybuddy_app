//  Purpose:
//  - Firestore-backed repository for chat threads.
//  - Listens for a user's thread list and ensures a deterministic two-user thread id.
//

import Foundation
import FirebaseFirestore
import FirebaseAuth

// MARK: - ChatRepository
// Data access layer for chat threads (Firestore reads/writes and listeners).
final class ChatRepository {
    // Shared Firestore instance used for thread queries and updates.
    private let db = Firestore.firestore()

    // Listen to all threads where the given `uid` participates.
    // Emits an ordered array of `ThreadRow` whenever Firestore changes (real-time updates).
    func listenThreads(for uid: String,
                       onChange: @escaping ([ThreadRow]) -> Void) -> ListenerRegistration {
        // Query: filter by membership and order by most recently updated.
        db.collection("threads")
            .whereField("memberUids", arrayContains: uid)
            .order(by: "updatedAt", descending: true) // may prompt index the first time
            .addSnapshotListener { snap, _ in
                guard let docs = snap?.documents else { return }
                // Transform Firestore documents into lightweight `ThreadRow` view models.
                let rows: [ThreadRow] = docs.compactMap { d in
                    let data = d.data()
                    let id = d.documentID
                    // Read participating member UIDs for this thread.
                    let members = data["memberUids"] as? [String] ?? []
                    let lastText = data["lastMessageText"] as? String ?? ""
                    let ts = (data["updatedAt"] as? Timestamp)?.dateValue()
                    // Per-user unread counters map; default to 0 for the current user if missing.
                    let unreadMap = data["unreadByUid"] as? [String: Int] ?? [:]
                    let unread = unreadMap[uid] ?? 0

                    // Choose the counterpart ("other") member as the peer for row rendering.
                    guard let peerUid = members.first(where: { $0 != uid }) else { return nil }
                    // Prefer cached peer name/avatars stored on the thread for fast list rendering.
                    let peerName = (data["peerDisplayNames"] as? [String: String])?[peerUid]
                        ?? data["peerName_\(peerUid)"] as? String
                        ?? "StudyBuddy"
                    let avatarString = (data["peerAvatarURLs"] as? [String: String])?[peerUid]
                        ?? data["peerAvatar_\(peerUid)"] as? String
                    let avatarURL = avatarString.flatMap { URL(string: $0) }

                    return ThreadRow(id: id,
                                     peerUid: peerUid,
                                     peerName: peerName,
                                     peerAvatarURL: avatarURL,
                                     lastText: lastText,
                                     lastAt: ts,
                                     unread: unread)
                }
                // Deliver the latest ordered rows to the UI layer.
                onChange(rows)
            }
    }

    // Create or fetch a deterministic thread ID for a pair of users.
    // Ensures stable `threads/{currentUid_peerUid}` document and seeds peer snapshots.
    func ensureThread(currentUid: String,
                      peerUid: String,
                      peerName: String,
                      peerAvatarURL: String?) async throws -> String {
        // Deterministic ordering so the same pair yields the same document path.
        let ids = [currentUid, peerUid].sorted()
        let threadId = ids.joined(separator: "_")
        let ref = db.collection("threads").document(threadId)

        // Check if the thread document already exists before creating.
        let exists = try await ref.getDocument().exists
        if !exists {
            // Seed minimal fields for a new thread (timestamps, members, unread map, last message).
            var payload: [String: Any] = [
                "memberUids": ids,
                "createdAt": FieldValue.serverTimestamp(),
                "updatedAt": FieldValue.serverTimestamp(),
                "lastMessageText": "",
                "unreadByUid": [currentUid: 0, peerUid: 0]
            ]
            // Cache participant display names to avoid extra lookups on the thread list screen.
            payload["peerDisplayNames"] = [
                currentUid: Auth.auth().currentUser?.displayName ?? "You",
                peerUid: peerName
            ]
            // Optionally cache avatar URLs for fast list thumbnails.
            if let url = peerAvatarURL {
                payload["peerAvatarURLs"] = [
                    currentUid: Auth.auth().currentUser?.photoURL?.absoluteString ?? "",
                    peerUid: url
                ]
            }
            // Write the document (merge to be idempotent if retried).
            try await ref.setData(payload, merge: true)
        }
        return threadId
    }
}

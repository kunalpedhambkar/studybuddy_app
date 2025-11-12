//  Purpose:
//  - Lightweight value type representing a single chat thread row for list rendering.
//  - Intended for SwiftUI lists (Identifiable + Hashable) and basic diffing.
//
import Foundation

// MARK: - ThreadRow
// Model for displaying a conversation in the threads list.

struct ThreadRow: Identifiable, Hashable {
    // Firestore thread document ID (stable unique key).
    let id: String                   // thread docId
    // UID of the other participant in the thread.
    let peerUid: String
    // Display name of the other participant.
    let peerName: String
    // Optional remote avatar URL for the peer (can be nil if not set).
    let peerAvatarURL: URL?
    // Last message preview text shown in the row.
    let lastText: String
    // Timestamp of the last message (nil if unknown or never).
    let lastAt: Date?
    // Unread message count badge for the thread.
    let unread: Int
}

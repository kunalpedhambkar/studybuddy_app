import Foundation

/// Represents a potential chat peer with their Firestore document ID and profile
struct ChatPeer: Identifiable, Hashable {
    /// Firestore document ID (user's UID)
    let id: String
    
    /// The user's profile information
    let profile: AppUserProfile
    
    /// Convenience accessor for display name
    var displayName: String {
        profile.displayName ?? "User"
    }
    
    /// Convenience accessor for email
    var email: String {
        profile.email ?? ""
    }
    
    /// Convenience accessor for avatar URL
    var avatarURL: URL? {
        if let urlString = profile.photoURL {
            return URL(string: urlString)
        }
        return nil
    }
    
    // MARK: - Hashable Conformance
    
    func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }
    
    static func == (lhs: ChatPeer, rhs: ChatPeer) -> Bool {
        lhs.id == rhs.id
    }
}

// This file defines the local SwiftData model representing a signed-in user.
//

import Foundation
import SwiftData

// MARK: - SwiftData Model
// `AppUserLocal` is the on-device profile cached via SwiftData.
// It mirrors core user attributes needed for offline UX and quick boot.
@Model
final class AppUserLocal {
    // Stable unique identifier for the user; marked unique at the storage layer.
    @Attribute(.unique) var uid: String

    // Display name shown across the app (profile header, chats, etc.).
    var name: String
    // University/Institution the user is affiliated with.
    var university: String
    // Primary field of study for the user.
    var major: String
    // List of enrolled/interest subjects (used for matching, filters, and recommendations).
    var subjects: [String]

    // Remote URL of the avatar image, if any (could be CDN or Firebase Storage).
    var avatarURL: String?
    // Avatar rendering style token (e.g., "adventurer", "bottts", etc.) for generated avatars.
    var avatarStyle: String?
    // Seed used to deterministically generate the avatar variant.
    var avatarSeed: String?

    // Last time this local record was updated; useful for sync freshness checks.
    var updatedAt: Date

    // MARK: - Initializer
    // Creates a local user model.
    // - Parameters:
    //   - uid: Persistent unique ID for the user.
    //   - name: User display name; defaults to empty string until profile completion.
    //   - university: University/institution name; defaults to empty.
    //   - major: Major/primary discipline; defaults to empty.
    //   - subjects: Subject tags for discovery/matching; defaults to empty list.
    //   - avatarURL: Optional remote image URL for the avatar.
    //   - avatarStyle: Optional style key for generated avatars.
    //   - avatarSeed: Optional seed for deterministic avatar generation.
    //   - updatedAt: Timestamp for last local mutation; defaults to `.now`.
    init(uid: String,
         name: String = "",
         university: String = "",
         major: String = "",
         subjects: [String] = [],
         avatarURL: String? = nil,
         avatarStyle: String? = nil,
         avatarSeed: String? = nil,
         updatedAt: Date = .now) {
        self.uid = uid
        self.name = name
        self.university = university
        self.major = major
        self.subjects = subjects
        self.avatarURL = avatarURL
        self.avatarStyle = avatarStyle
        self.avatarSeed = avatarSeed
        self.updatedAt = updatedAt
    }
}

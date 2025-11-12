// This struct manages local storage of user profiles using SwiftData.

import Foundation
import SwiftData

struct LocalProfileStore {
    /// Fetch a user profile by uid from the local store.
    /// - Parameters:
    ///   - uid: The unique identifier for the user.
    ///   - context: The SwiftData model context to perform fetch.
    /// - Returns: The matching AppUserLocal object or nil if not found.
    static func get(uid: String, in context: ModelContext) -> AppUserLocal? {
        // Define a fetch descriptor filtering by uid and sorting by updatedAt descending.
        let descriptor = FetchDescriptor<AppUserLocal>(
            predicate: #Predicate { $0.uid == uid },
            sortBy: [SortDescriptor(\.updatedAt, order: .reverse)]
        )
        // Attempt to fetch and return the first matching user.
        return try? context.fetch(descriptor).first
    }

    /// Insert or update a user profile locally.
    /// - Parameters:
    ///   - uid: The unique identifier for the user.
    ///   - name: The user's name.
    ///   - university: The user's university.
    ///   - major: The user's major.
    ///   - subjects: List of subjects the user studies.
    ///   - avatarURL: Optional URL string for the user's avatar image.
    ///   - avatarStyle: Optional style descriptor for the avatar.
    ///   - avatarSeed: Optional seed string for avatar generation.
    ///   - context: The SwiftData model context to perform insert or update.
    static func upsert(
        uid: String,
        name: String,
        university: String,
        major: String,
        subjects: [String],
        avatarURL: String?,
        avatarStyle: String?,
        avatarSeed: String?,
        in context: ModelContext
    ) {
        // Check if a profile already exists for the given uid.
        if let existing = get(uid: uid, in: context) {
            // Update existing profile fields.
            existing.name = name
            existing.university = university
            existing.major = major
            existing.subjects = subjects
            existing.avatarURL = avatarURL
            existing.avatarStyle = avatarStyle
            existing.avatarSeed = avatarSeed
            existing.updatedAt = .now // Update timestamp.
        } else {
            // Create a new profile if none exists.
            let fresh = AppUserLocal(
                uid: uid,
                name: name,
                university: university,
                major: major,
                subjects: subjects,
                avatarURL: avatarURL,
                avatarStyle: avatarStyle,
                avatarSeed: avatarSeed,
                updatedAt: .now
            )
            // Insert the new profile into context.
            context.insert(fresh)
        }
        // Save changes to the context, ignoring errors.
        try? context.save()
    }

    /// Delete a user profile from local store on sign-out.
    /// - Parameters:
    ///   - uid: The unique identifier for the user to delete.
    ///   - context: The SwiftData model context to perform deletion.
    static func delete(uid: String, in context: ModelContext) {
        // Attempt to fetch the existing profile.
        if let existing = get(uid: uid, in: context) {
            // Delete the profile from context.
            context.delete(existing)
            // Save changes to the context, ignoring errors.
            try? context.save()
        }
    }
}

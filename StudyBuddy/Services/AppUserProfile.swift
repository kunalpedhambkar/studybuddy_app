//  Purpose:
//  - Serializable profile model mirrored in Firestore.
//  - Repository functions to create/update/listen for profile changes and keep SwiftData in sync.
//

import Foundation
import FirebaseAuth
import FirebaseFirestore
import SwiftData

// MARK: - AppUserProfile
// Data model for a user's profile as stored in Firestore and used in the app.
struct AppUserProfile: Codable {
    // Stable user identifier (matches Firebase Auth UID).
    let uid: String
    // Display name from Auth or profile edits (optional).
    var displayName: String?
    // Primary email address associated with the account (optional).
    var email: String?
    // Public URL for the user's avatar image (optional).
    var photoURL: String?

    // University/institution name for matching and discovery (optional).
    var university: String?
    // Major/discipline for matching and discovery (optional).
    var major: String?
    // Subject tags used for recommendations and filtering (optional).
    var subjects: [String]?

    // When the profile document was created.
    var createdAt: Date
    // When the user last authenticated or the profile was touched.
    var lastLoginAt: Date
}


// MARK: - UserRepository
// Firestore-backed helpers for creating, updating, and observing the current user's profile.
enum UserRepository {
    // Shared Firestore handle for profile operations.
    private static var db: Firestore { Firestore.firestore() }

    // Updates the current user's profile fields (partial merge).
    // - Parameters:
    //   - university, major: Optional text fields (ignored if blank).
    //   - subjects: Replaces the stored subjects array.
    //   - modelContext: Optional SwiftData context to upsert local cache.
    static func updateMyProfile(university: String?, major: String?, subjects: [String], modelContext: ModelContext? = nil) async throws {
        // Require an authenticated user; otherwise, abort with an error.
        guard let uid = Auth.auth().currentUser?.uid else { throw NSError(domain: "Auth", code: -1) }
        var data: [String: Any] = [:]
        // Include non-empty university value.
        if let u = university, !u.trimmingCharacters(in: .whitespaces).isEmpty {
            data["university"] = u
        }
        // Include non-empty major value.
        if let m = major, !m.trimmingCharacters(in: .whitespaces).isEmpty {
            data["major"] = m
        }
        // Replace subjects with provided list.
        data["subjects"] = subjects
        // Touch lastLoginAt to reflect activity.
        data["lastLoginAt"] = Timestamp(date: Date())
        // Merge updates into the `profiles/{uid}` document.
        try await db.collection("profiles").document(uid).setData(data, merge: true)
        // Keep local SwiftData cache in sync with remote values.
        if let ctx = modelContext {
            LocalProfileStore.upsert(
                uid: uid,
                name: Auth.auth().currentUser?.displayName ?? "",
                university: university ?? "",
                major: major ?? "",
                subjects: subjects,
                avatarURL: nil,
                avatarStyle: nil,
                avatarSeed: nil,
                in: ctx
            )
        }
    }
    // Subscribes to real-time updates for the given profile document.
    // Returns a ListenerRegistration; the caller should retain and remove it when no longer needed.
    static func listenMyProfile(uid: String, onChange: @escaping ([String: Any]?) -> Void) -> ListenerRegistration {
            let ref = Firestore.firestore().collection("profiles").document(uid)
            return ref.addSnapshotListener { snapshot, _ in
                onChange(snapshot?.data())
            }
        }

    // Creates the profile document if it does not exist; otherwise updates lastLoginAt.
    // Also mirrors essential fields into the local SwiftData store for quick boot.
    static func ensureProfile(for user: User, modelContext: ModelContext? = nil) async throws {
        // Reference to `profiles/{uid}` for the authenticated user.
        let ref = db.collection("profiles").document(user.uid)
        let snapshot = try await ref.getDocument()
        // First-time login: seed profile document with defaults.
        if !snapshot.exists {
            // Base fields captured from Auth (displayName, email, photoURL) and timestamps.
            let data: [String: Any] = [
                "uid": user.uid,
                "displayName": user.displayName ?? "",
                "email": user.email ?? "",
                "photoURL": user.photoURL?.absoluteString ?? "",
                "createdAt": Timestamp(date: Date()),
                "lastLoginAt": Timestamp(date: Date())
            ]
            try await ref.setData(data)
            if let ctx = modelContext {
                LocalProfileStore.upsert(
                    uid: user.uid,
                    name: user.displayName ?? "",
                    university: "",
                    major: "",
                    subjects: [],
                    avatarURL: user.photoURL?.absoluteString,
                    avatarStyle: nil,
                    avatarSeed: nil,
                    in: ctx
                )
            }
        } else {
            // Existing profile: update activity timestamp only.
            try await ref.updateData(["lastLoginAt": Timestamp(date: Date())])
            // Refresh local SwiftData with the latest remote profile fields.
            if let ctx = modelContext, let data = snapshot.data() {
                LocalProfileStore.upsert(
                    uid: user.uid,
                    name: (data["name"] as? String) ?? (data["displayName"] as? String) ?? user.displayName ?? "",
                    university: data["university"] as? String ?? "",
                    major: data["major"] as? String ?? "",
                    subjects: data["subjects"] as? [String] ?? [],
                    avatarURL: data["avatarURL"] as? String ?? (data["photoURL"] as? String),
                    avatarStyle: data["avatarStyle"] as? String,
                    avatarSeed: data["avatarSeed"] as? String,
                    in: ctx
                )
            }
        }
    }

    // Loads the current user's profile document once (no listener).
    // Useful for prefilling forms.
    static func loadMyProfile() async throws -> [String: Any]? {
        guard let uid = Auth.auth().currentUser?.uid else { return nil }
        let snap = try await db.collection("profiles").document(uid).getDocument()
        return snap.data()
    }
}

// MARK: - Completeness helpers
// Utility computed properties for form validation and gating.
extension AppUserProfile {
    // Returns user-friendly names of fields that are required but missing.
    var missingRequiredFields: [String] {
        var missing: [String] = []
        if (university?.isEmpty ?? true) { missing.append("University") }
        if (major?.isEmpty ?? true) { missing.append("Major") }
        if ((subjects ?? []).isEmpty) { missing.append("Subjects") }
        return missing
    }
    // Convenience flag for whether all required fields are present.
    var isComplete: Bool { missingRequiredFields.isEmpty }
}

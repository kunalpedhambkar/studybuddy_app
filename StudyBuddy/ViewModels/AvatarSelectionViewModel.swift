// ViewModel to handle avatar selection and saving avatar data to Firestore

// ViewModels/AvatarSelectionViewModel.swift
import Foundation
import FirebaseFirestore

@MainActor
final class AvatarSelectionViewModel: ObservableObject {
    @Published var options: [(style: DiceBearAPIService, seed: String, url: URL?)] = [] // Available avatar options with style, seed, and URL
    @Published var isSaving = false // Tracks if avatar selection is currently being saved
    @Published var errorMessage: String? // Stores error messages from Firestore operations

    private let userId: String // Current user's unique identifier
    private let displayName: String // Current user's display name
    private let db = Firestore.firestore() // Firestore database reference

    init(userId: String, displayName: String) {
        self.userId = userId
        self.displayName = displayName
        buildOptions() // Initialize avatar options on creation
    }

    func buildOptions() {
        // Generate 5 deterministic seeds based on display name and userId variants
        let base = displayName.trimmingCharacters(in: .whitespacesAndNewlines)
        let seeds = [
            base,
            base + "-01",
            base + "-02",
            userId,
            userId + "-A"
        ]
        // Define corresponding avatar styles
        let styles: [DiceBearAPIService] = [.initials, .identicon, .bottts, .shapes, .thumbs]

        // Build avatar options by pairing styles and seeds with generated URLs
        options = zip(styles, seeds).map { style, seed in
            (style, seed, AvatarService.url(style: style, seed: seed, size: 160))
        }
    }

    /// Persist selected avatar style and seed to Firestore profile
    /// Called when user saves their avatar choice
    func saveSelection(style: DiceBearAPIService, seed: String, url: URL?) async {
        isSaving = true
        defer { isSaving = false }
        do {
            try await db.collection("profiles").document(userId).setData([
                "avatarStyle": style.rawValue,
                "avatarSeed": seed,
                "avatarURL": url?.absoluteString as Any
            ], merge: true)
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    /// Clear avatar fields in Firestore profile to skip avatar selection
    /// Called when user chooses to skip avatar customization
    func skip() async {
        isSaving = true
        defer { isSaving = false }
        do {
            try await db.collection("profiles").document(userId).setData([
                "avatarStyle": FieldValue.delete(),
                "avatarSeed": FieldValue.delete(),
                "avatarURL": FieldValue.delete()
            ], merge: true)
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}

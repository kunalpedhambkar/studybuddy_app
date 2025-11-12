// This class provides a singleton wrapper around Firebase Authentication and Firestore for easy global access.

import Foundation
import FirebaseAuth
import FirebaseFirestore

final class FirebaseManager {
    // Provides a globally accessible instance of FirebaseManager
    static let shared = FirebaseManager()
    
    // Private initializer to enforce singleton pattern
    private init() {}
    
    // Manages user authentication with Firebase Auth
    let auth = Auth.auth()
    
    // Handles Firestore database operations
    let db = Firestore.firestore()
}

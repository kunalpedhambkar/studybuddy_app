//  Purpose:
//  - Authentication service protocol and implementation using Firebase + Google Sign-In.
//  - Provides a clean async sign-in flow and exposes a lightweight current user model.
//
import Foundation
import FirebaseAuth
import FirebaseCore
import GoogleSignIn
import UIKit

// MARK: - AuthServicing
// Abstraction for auth operations (current user, Google sign-in, sign-out).

protocol AuthServicing {
    // Currently authenticated user mapped to local model, if any.
    var currentUser: AppUserLocal? { get }
    // Launch Google sign-in and return the authenticated local user model.
    func signInWithGoogle() async throws -> AppUserLocal
    // Sign out from Firebase and Google providers.
    func signOut() throws
}

// MARK: - AuthService
// Concrete implementation backed by FirebaseAuth and GoogleSignIn.
final class AuthService: AuthServicing {
    // Firebase Auth handle sourced from a shared FirebaseManager.
    private let auth = FirebaseManager.shared.auth

    // Map Firebase's current user to the local SwiftData model.
    var currentUser: AppUserLocal? {
        guard let user = auth.currentUser else { return nil }
        return AppUserLocal.fromFirebaseUser(user)
    }

    // Google sign-in flow using Swift concurrency.
    // 1) Read clientID from Firebase, 2) present GIDSignIn UI, 3) exchange tokens, 4) sign into Firebase.
    func signInWithGoogle() async throws -> AppUserLocal {
        // Verify Firebase clientID exists in configuration (GoogleService-Info.plist).
        guard let clientID = FirebaseApp.app()?.options.clientID else {
            throw AuthError.misconfigured("Missing Firebase clientID")
        }

        // Obtain the root view controller for presenting the Google sign-in sheet.
        guard let rootVC = Self.rootViewController else {
            throw AuthError.misconfigured("Unable to find root view controller")
        }

        // Configure Google Sign-In with the Firebase-provided clientID.
        let config = GIDConfiguration(clientID: clientID)
        GIDSignIn.sharedInstance.configuration = config

        // Bridge callback-based API into async/await with a throwing continuation.
        let user = try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<GIDSignInResult, Error>) in
            GIDSignIn.sharedInstance.signIn(withPresenting: rootVC) { result, error in
                if let error = error {
                    continuation.resume(throwing: error)
                    return
                }
                guard let result = result else {
                    continuation.resume(throwing: AuthError.unknown)
                    return
                }
                continuation.resume(returning: result)
            }
        }

        // Extract Google's ID token (JWT) for Firebase credential exchange.
        guard let idToken = user.user.idToken?.tokenString else {
            throw AuthError.misconfigured("Missing Google ID token")
        }

        let accessToken = user.user.accessToken.tokenString
        // Build a Firebase credential from Google tokens.
        let credential = GoogleAuthProvider.credential(withIDToken: idToken, accessToken: accessToken)

        // Complete sign-in to Firebase and map to the local user model.
        let authResult = try await auth.signIn(with: credential)
        return AppUserLocal.fromFirebaseUser(authResult.user)
    }

    // Sign out of both Firebase and the Google provider session.
    func signOut() throws {
        try auth.signOut()
        GIDSignIn.sharedInstance.signOut()
    }

    // MARK: - Helpers

    // Resolve the top-most root view controller for presenting sign-in UI.
    // Uses the key window from the first connected UIWindowScene.
    private static var rootViewController: UIViewController? {
        // Find the key window among connected scenes.
        let scenes = UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
        let window = scenes.first?.windows.first { $0.isKeyWindow }
        return window?.rootViewController
    }

    // Auth-specific errors for clearer diagnostics.
    // Surfaces configuration issues and unknown failures.
    enum AuthError: LocalizedError {
        case misconfigured(String)
        case unknown

        // User-facing error messages.
        var errorDescription: String? {
            switch self {
            case .misconfigured(let msg): return msg
            case .unknown: return "Unknown authentication error."
            }
        }
    }
}

// MARK: - Mapping
// Helper to convert a FirebaseAuth.User into the local AppUserLocal entity.
extension AppUserLocal {
    // Build a minimal local snapshot from Firebase user data for app state.
    static func fromFirebaseUser(_ user: FirebaseAuth.User) -> AppUserLocal {
        AppUserLocal(
            uid: user.uid,
            name: user.displayName ?? "",
            university: "",
            major: "",
            subjects: [],
            avatarURL: user.photoURL?.absoluteString,
            avatarStyle: nil,
            avatarSeed: nil,
            updatedAt: Date()
        )
    }
}

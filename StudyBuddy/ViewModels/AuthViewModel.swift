// This ViewModel handles user authentication logic including sign-in with Google and sign-out,
// using Firebase and Google Sign-In SDKs.

import Foundation
import FirebaseAuth
import GoogleSignIn
import UIKit

@MainActor
final class AuthViewModel: ObservableObject {
    @Published var user: User? // Stores the currently signed-in Firebase user
    private var handle: AuthStateDidChangeListenerHandle? // Listener for Firebase Auth state changes

    init() {
        // Add listener to Firebase Auth state changes to update `user` property accordingly
        handle = Auth.auth().addStateDidChangeListener { _, user in
            self.user = user
        }
    }
    deinit {
        // Remove the Firebase Auth state change listener to clean up resources
        if let h = handle { Auth.auth().removeStateDidChangeListener(h) }
    }

    // Finds the top-most visible view controller to present the Google Sign-In UI
    private func presentingViewController() -> UIViewController? {
        // Find the key window's root view controller, then climb to the top-most presented VC
        let root = UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .flatMap { $0.windows }
            .first(where: { $0.isKeyWindow })?
            .rootViewController

        func topVC(_ base: UIViewController?) -> UIViewController? {
            if let nav = base as? UINavigationController { return topVC(nav.visibleViewController) }
            if let tab = base as? UITabBarController { return topVC(tab.selectedViewController) }
            if let presented = base?.presentedViewController { return topVC(presented) }
            return base
        }
        return topVC(root)
    }

    // Signs in the user with Google using Firebase and Google Sign-In SDKs
    func signInWithGoogle() async throws -> User {
        // Step 1: Obtain the presenting view controller for Google account picker UI
        guard let presenting = presentingViewController() else {
            throw NSError(domain: "Auth", code: -1,
                          userInfo: [NSLocalizedDescriptionKey: "No presenting view controller"])
        }

        // Step 2: Present Google account picker asynchronously
        let result = try await GIDSignIn.sharedInstance.signIn(withPresenting: presenting)

        // Step 3: Retrieve Google ID token and access token to create Firebase credential
        guard let idToken = result.user.idToken?.tokenString else {
            throw NSError(domain: "Auth", code: -2,
                          userInfo: [NSLocalizedDescriptionKey: "Missing Google ID token"])
        }
        let accessToken = result.user.accessToken.tokenString
        let credential = GoogleAuthProvider.credential(withIDToken: idToken, accessToken: accessToken)

        // Step 4: Sign in to Firebase with the Google credential asynchronously
        let authResult = try await Auth.auth().signIn(with: credential)
        let user = authResult.user

        // Step 5: Ensure the user profile exists or is created in the app's backend
        try await UserRepository.ensureProfile(for: user)
        return user
    }

    // Signs out the user from both Firebase and Google, and clears the local user state
    func signOut() throws {
        try Auth.auth().signOut()
        GIDSignIn.sharedInstance.signOut()
        user = nil
    }
}

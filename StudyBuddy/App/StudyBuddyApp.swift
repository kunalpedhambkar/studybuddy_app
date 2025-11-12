//  Purpose:
//  - Defines the app entry point and dependency wiring.
//  - Configures Firebase and Google Sign-In.
//  - Provides shared view models via EnvironmentObject.
//  - Sets up SwiftData model container.
//
import SwiftUI
import FirebaseCore
import FirebaseAuth
import GoogleSignIn
import SwiftData

// MARK: - App Entry Point
/// `StudyBuddyApp` is the application entry point. It initializes SDKs
/// and wires shared state (auth, home) into the SwiftUI environment.

@main
struct StudyBuddyApp: App {
    /// Authentication state shared across the app (login/logout, current user, etc.).
    @StateObject private var auth = AuthViewModel()
    /// App-level home/dashboard state shared across tabs.
    @StateObject private var home = HomeViewModel()

    // MARK: - SDK Configuration
    init() {
        // Initialize Firebase (reads GoogleService-Info.plist and sets up default app).
        FirebaseApp.configure()
        // Configure Google Sign-In using the Client ID from Firebase options.
        if let clientID = FirebaseApp.app()?.options.clientID {
            // Provide a `GIDConfiguration` so GoogleSignIn can present sign-in flows.
            GIDSignIn.sharedInstance.configuration = GIDConfiguration(clientID: clientID)
        }
    }

    // MARK: - Scene & Root View Routing
    // Defines the main window group and routes between authenticated
    // and unauthenticated shells based on `auth.user`.
    var body: some Scene {
        WindowGroup {
            // Router returns a concrete view for both states to avoid empty scenes.
            // - When `auth.user` is non-nil → show `RootTabView` (main app shell).
            // - Otherwise → show `SplashView` (onboarding/auth entry).
            Group {
                if auth.user != nil {
                    // Main authenticated shell; depends on home-level state via EnvironmentObject.
                    RootTabView()
                    // Inject shared `HomeViewModel` for downstream views.
                        .environmentObject(home)
                } else {
                    // Public/unauthenticated entry (e.g., logo, sign-in options, warm start).
                    SplashView()
                }
            }
            // Provide `AuthViewModel` to the entire scene hierarchy.
            .environmentObject(auth)
            // Configure SwiftData container for local persistence of `AppUserLocal`.
            .modelContainer(for: [AppUserLocal.self])
        }
    }
}

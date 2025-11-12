// This SwiftUI view controls the authentication flow and decides whether to show the main app (RootTabView) or the Splash/login screen. It also prompts the user for avatar setup if needed.

import SwiftUI
import FirebaseFirestore

struct AuthGate: View {
    @EnvironmentObject var auth: AuthViewModel
    @State private var showAvatarSheet = false // Controls display of avatar selection modal

    var body: some View {
        Group {
            if auth.user != nil {
                RootTabView()
            } else {
                SplashView()
            }
        }
        .sheet(isPresented: $showAvatarSheet) {
            // Present avatar selection screen after sign-in if needed
            if let uid = auth.user?.uid {
                AvatarSelectionView(userId: uid,
                                    displayName: auth.user?.displayName ?? "You")
            }
        }
        // Fetch user profile from Firestore to check if avatar data is missing
        // Trigger avatar sheet if avatarSeed and avatarURL are both nil
        .task {
            guard let uid = auth.user?.uid else { return }
            do {
                let snap = try await Firestore.firestore()
                    .collection("profiles")
                    .document(uid)
                    .getDocument()
                let data = snap.data() ?? [:]
                let avatarSeed = data["avatarSeed"] as? String
                let avatarURL = data["avatarURL"] as? String
                if avatarSeed == nil && avatarURL == nil {
                    showAvatarSheet = true
                }
            } catch {
                // If profile doc read fails, do not block UI; optionally log
                print("Profile fetch error: \(error.localizedDescription)")
            }
        }
    }
}

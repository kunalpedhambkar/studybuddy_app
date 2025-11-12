// Splash screen for StudyBuddy, displaying the app logo and handling Google sign-in.
//

import SwiftUI

struct SplashView: View {
    // auth manages user authentication state and actions
    @EnvironmentObject var auth: AuthViewModel
    // showName controls the animation for revealing the app name and button
    @State private var showName = false
    // isSigningIn disables the button and shows progress text during sign-in
    @State private var isSigningIn = false
    // signInError holds any error message from the Google sign-in process
    @State private var signInError: String? = nil

    var body: some View {
        // ZStack layers the splash background and the main content
        ZStack {
            // Solid black background for splash
            Color.black.ignoresSafeArea()

            VStack(spacing: 12) {
                // App logo and name; logo always visible, name animates in
                VStack(spacing: 6) {
                    // App logo image
                    Image("SplashLogo")
                        .renderingMode(.template)
                        .resizable()
                        .scaledToFit()
                        .frame(width: 220, height: 220)
                        .foregroundStyle(.white)
                        .accessibilityHidden(true)

                    // Animated app name text
                    Text("StudyBuddy")
                        .font(.custom("Arial Rounded MT Bold", size: 34))
                        .italic()
                        .foregroundColor(.white)
                        .opacity(showName ? 1 : 0)
                        .offset(y: showName ? 0 : 8)
                }

                // Google sign-in button, animates in after logo
                Button {
                    // Launch Google sign-in asynchronously
                    Task {
                        isSigningIn = true
                        defer { isSigningIn = false }
                        do {
                            _ = try await auth.signInWithGoogle()
                            // Navigation happens at app root when auth.user updates
                        } catch {
                            signInError = error.localizedDescription
                        }
                    }
                } label: {
                    HStack(spacing: 12) {
                        Image(systemName: "globe")
                        Text(isSigningIn ? "Signing in..." : "Continue with Google").bold()
                    }
                    .padding()
                    .frame(maxWidth: .infinity)
                }
                .background(.blue.opacity(0.9))
                .foregroundStyle(.white)
                .clipShape(RoundedRectangle(cornerRadius: 30))
                .disabled(isSigningIn)
                .padding(.horizontal, 40)
                .opacity(showName ? 1 : 0)
                .offset(y: showName ? 0 : 8)
                .animation(.easeOut(duration: 0.4).delay(0.2), value: showName)
            }
        }
        // Animate name and button in after a short delay
        .task {
            try? await Task.sleep(nanoseconds: 400_000_000) // brief pause
            withAnimation(.easeOut(duration: 0.35)) {
                showName = true
            }
        }
        // Show alert if sign-in fails
        .alert("Sign-in failed", isPresented: .constant(signInError != nil), presenting: signInError) { _ in
            Button("OK", role: .cancel) { signInError = nil }
        } message: { err in
            Text(err)
        }
        .accessibilityLabel(Text("StudyBuddy starting"))
    }

    private func signIn() async {
        // Alternative sign-in logic (not used in main view)
        isSigningIn = true
        defer { isSigningIn = false }
        do {
            _ = try await auth.signInWithGoogle()
            // Navigation is handled by StudyBuddyApp when auth.user changes.
        } catch {
            await MainActor.run { signInError = error.localizedDescription }
            print("Sign in failed: \(error.localizedDescription)")
        }
    }
}

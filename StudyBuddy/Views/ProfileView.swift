// This SwiftUI view displays the user's profile, loads academic details from Firestore or local cache,
// and supports editing the profile and signing out.

import SwiftUI
import FirebaseAuth
import GoogleSignIn
import FirebaseFirestore
import SwiftData

struct ProfileView: View {
    @EnvironmentObject var auth: AuthViewModel // Manages user authentication state and actions
    @Environment(\.modelContext) private var modelContext // Provides SwiftData context for local data operations
    @Query private var localProfiles: [AppUserLocal] // Cached local profiles from SwiftData for offline access
    @State private var showEditProfile = false // Controls presentation of the edit profile sheet
    @State private var university: String = "" // User's university name
    @State private var major: String = "" // User's major field of study
    @State private var subjects: [String] = [] // List of user's subjects
    @State private var avatarURLString: String? = nil // URL string for user's avatar image
    private var user: User? { Auth.auth().currentUser } // Current Firebase authenticated user

    var body: some View {
        NavigationStack {
            List {
                // Header section showing avatar, name, and email
                Section {
                    HStack(spacing: 16) {
                        AvatarView(url: avatarURLString.flatMap(URL.init(string:)) ?? user?.photoURL)
                            .frame(width: 72, height: 72)
                        VStack(alignment: .leading, spacing: 4) {
                            Text(user?.displayName ?? "Your Profile")
                                .font(.title2).bold()
                            Text(user?.email ?? "No email")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                    }
                    .padding(.vertical, 4)
                }
                
                // Academic profile section displaying university, major, and subjects
                Section("Academic") {
                    LabeledContent("University", value: university.isEmpty ? "—" : university)
                    LabeledContent("Major", value: major.isEmpty ? "—" : major)
                    if !subjects.isEmpty {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("Subjects")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                            Text(subjects.joined(separator: ", "))
                                .font(.body)
                        }
                        .padding(.vertical, 4)
                    }
                }
                
                // Section with buttons to edit profile and sign out
                Section {
                    Button {
                        showEditProfile = true
                    } label: {
                        HStack {
                            Image(systemName: "pencil")
                            Text("Edit Profile")
                        }
                    }

                    Button(role: .destructive) {
                        do {
                            try auth.signOut()
                        } catch {
                            print("Sign out failed: \(error.localizedDescription)")
                        }
                    } label: {
                        HStack {
                            Image(systemName: "rectangle.portrait.and.arrow.right")
                            Text("Sign out")
                        }
                    }
                }
#if DEBUG
                // Debug-only section to seed sample profiles for testing
                if user?.email == "pedhambkarkunal@gmail.com" {
                    Section {
                        Button {
                            Task { try? await DevSeeder.seedProfiles(count: 100) }
                        } label: {
                            Label("Seed 100 Sample Profiles", systemImage: "tray.and.arrow.down.fill")
                        }
                    }
                }
#endif
            }
            .navigationTitle("Profile")
            .task {
                await loadProfile() // Load profile data when view appears
            }
            .sheet(isPresented: $showEditProfile, onDismiss: {
                Task { await loadProfile() } // Reload profile after editing
            }) {
                EditProfileView()
            }
        }
    }
    
    @MainActor
    private func loadProfile() async {
        guard let uid = user?.uid else { return }
        // Check for cached profile data locally first
        if let local = localProfiles.first(where: { $0.uid == uid }) {
            self.university = local.university
            self.major = local.major
            self.subjects = local.subjects
            self.avatarURLString = local.avatarURL
            return
        }
        do {
            // Fetch profile document from Firestore
            let snap = try await Firestore.firestore().collection("profiles").document(uid).getDocument()
            let data = snap.data() ?? [:]
            self.university = (data["university"] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            self.major = (data["major"] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            self.subjects = data["subjects"] as? [String] ?? []
            // Avatar: prefer stored URL, otherwise generate using DiceBear API
            if let storedURL = data["avatarURL"] as? String, !storedURL.isEmpty {
                self.avatarURLString = storedURL
            } else if let seed = (data["avatarSeed"] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines), !seed.isEmpty {
                let style = (data["avatarStyle"] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines)
                let urlString = DiceBearAPIService.shared.avatarURL(for: seed, style: DiceBearAPIService(rawValue: style ?? "bottts") ?? .bottts)
                self.avatarURLString = urlString
                // Update or insert local profile cache in SwiftData
                if let uid = user?.uid {
                    LocalProfileStore.upsert(
                        uid: uid,
                        name: user?.displayName ?? "",
                        university: self.university,
                        major: self.major,
                        subjects: self.subjects,
                        avatarURL: self.avatarURLString,
                        avatarStyle: (data["avatarStyle"] as? String) ?? nil,
                        avatarSeed: (data["avatarSeed"] as? String) ?? nil,
                        in: modelContext
                    )
                }
            } else {
                self.avatarURLString = nil
            }
        } catch {
            // Print error if fetching Firestore profile fails
            print("Profile fetch failed: \(error.localizedDescription)")
        }
    }
}

private struct AvatarView: View {
    let url: URL?
    var body: some View {
        Group {
            if let url = url {
                if #available(iOS 15.0, *) {
                    AsyncImage(url: url) { phase in
                        switch phase {
                        case .success(let image): image.resizable().scaledToFill()
                        case .failure(_): fallback
                        case .empty: ProgressView()
                        @unknown default: fallback
                        }
                    }
                } else {
                    fallback
                }
            } else {
                fallback
            }
        }
        .background(Color.secondary.opacity(0.1))
        .clipShape(Circle())
    }

    private var fallback: some View {
        Image(systemName: "person.crop.circle.fill")
            .resizable()
            .scaledToFill()
            .foregroundStyle(.secondary)
    }
}

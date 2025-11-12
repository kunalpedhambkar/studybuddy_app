// This view allows users to edit and update their profile information such as university, major, subjects, and avatar.

import SwiftUI
import FirebaseAuth
import MapKit // (kept for parity with NewSessionView styles if needed later)

struct EditProfileView: View {
    @Environment(\.dismiss) private var dismiss // Dismisses the view after saving or canceling
    @State private var university: String = "" // User's university input
    @State private var major: String = "" // User's major input
    @State private var subjectsCSV: String = ""   // Comma-separated subjects input
    @State private var isSaving = false // Tracks save operation status
    @State private var errorText: String? // Holds error message if save fails
    @State private var currentAvatarURL: String? = nil // URL of current avatar image
    @State private var showingAvatarSheet = false // Controls avatar selection sheet visibility
    @FocusState private var focusedField: Field? // Tracks which text field is focused
    private enum Field: Hashable { case university, major, subjects }

    var body: some View {
        NavigationStack { // Contains the form layout for editing profile data
            Form {
                avatarSection // Section to show and change avatar

                Section("Education") { // Education fields: university and major
                    TextField("University", text: $university)
                        .textInputAutocapitalization(.words)
                        .autocorrectionDisabled()
                        .focused($focusedField, equals: .university)

                    TextField("Major", text: $major)
                        .textInputAutocapitalization(.words)
                        .autocorrectionDisabled()
                        .focused($focusedField, equals: .major)
                }

                Section("Subjects") { // Subjects input and chips display
                    TextField("e.g. Calculus, Physics, Biology", text: $subjectsCSV)
                        .textInputAutocapitalization(.words)
                        .autocorrectionDisabled()
                        .keyboardType(.default)
                        .focused($focusedField, equals: .subjects)

                    let chips = subjectsCSV
                        .split(separator: ",")
                        .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
                        .filter { !$0.isEmpty } // Generate chips from comma-separated input

                    if !chips.isEmpty {
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 8) {
                                ForEach(chips, id: \.self) { s in
                                    Chip(text: s) // Display each subject as a chip
                                }
                            }
                            .padding(.vertical, 6)
                        }
                    }

                    Text("Separate subjects with commas. These help us match you with the right buddies and sessions.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }

                if let errorText {
                    Section {
                        Text(errorText).foregroundStyle(.red) // Show error message if any
                    }
                }
            }
            .navigationTitle("Edit Profile")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() } // Cancel button dismisses view
                }
            }
            .scrollContentBackground(.hidden)
            .background(Color(.systemGroupedBackground))
            .scrollDismissesKeyboard(.interactively)
            .task { await prefillIfAvailable() } // Load existing profile data
            .safeAreaInset(edge: .bottom) {
                Button {
                    Task { await save() } // Save changes action
                } label: {
                    HStack {
                        if isSaving { ProgressView() } else { Image(systemName: "checkmark.circle.fill") }
                        Text(isSaving ? "Saving…" : "Save Changes").fontWeight(.semibold)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(canSave ? Color.blue : Color.gray.opacity(0.3))
                    .foregroundStyle(.white)
                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .padding(.horizontal)
                }
                .disabled(!canSave || isSaving) // Disable if validation fails or saving in progress
                .background(.ultraThinMaterial)
            }
        }
    }

    private var canSave: Bool {
        // Enable save only if university and major are non-empty after trimming
        !university.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        !major.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    @ViewBuilder
    private var avatarSection: some View {
        // Section displaying current avatar and button to change it
        Section("Profile Picture") {
            VStack(spacing: 12) {
                avatarImage

                Button("Change Avatar") {
                    showingAvatarSheet = true
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.regular)
                .tint(.blue)
                .sheet(isPresented: $showingAvatarSheet) { avatarSheet }
                .onChange(of: showingAvatarSheet) { _, isPresented in
                    if !isPresented {
                        Task { await prefillIfAvailable() } // Refresh avatar after selection
                    }
                }
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 8)
            .listRowBackground(Color.clear)
        }
    }

    @ViewBuilder
    private var avatarImage: some View {
        // Displays current avatar image or default placeholder
        if let avatarURL = currentAvatarURL, let url = URL(string: avatarURL) {
            AsyncImage(url: url) { phase in
                switch phase {
                case .empty:
                    ProgressView()
                case .success(let image):
                    image
                        .resizable()
                        .scaledToFill()
                        .frame(width: 120, height: 120)
                        .clipShape(Circle())
                        .overlay(
                            Circle().stroke(Color(.quaternaryLabel), lineWidth: 1)
                        )
                        .shadow(color: Color.black.opacity(0.08), radius: 8, x: 0, y: 4)
                case .failure:
                    Image(systemName: "person.crop.circle.fill")
                        .resizable()
                        .scaledToFill()
                        .frame(width: 120, height: 120)
                        .clipShape(Circle())
                        .overlay(
                            Circle().stroke(Color(.quaternaryLabel), lineWidth: 1)
                        )
                        .shadow(color: Color.black.opacity(0.08), radius: 8, x: 0, y: 4)
                        .foregroundColor(.gray)
                @unknown default:
                    EmptyView()
                }
            }
        } else {
            Image(systemName: "person.crop.circle.fill")
                .resizable()
                .scaledToFill()
                .frame(width: 120, height: 120)
                .clipShape(Circle())
                .overlay(
                    Circle().stroke(Color(.quaternaryLabel), lineWidth: 1)
                )
                .shadow(color: Color.black.opacity(0.08), radius: 8, x: 0, y: 4)
                .foregroundColor(.gray)
        }
    }

    @ViewBuilder
    private var avatarSheet: some View {
        // Sheet for selecting a new avatar, requires current user ID
        if let uid = Auth.auth().currentUser?.uid {
            AvatarSelectionView(
                userId: uid,
                displayName: Auth.auth().currentUser?.displayName ?? "User"
            )
        }
    }

    private func prefillIfAvailable() async {
        // Loads existing profile data from Firestore to prefill form fields
        do {
            if let data = try await UserRepository.loadMyProfile() {
                university = (data["university"] as? String) ?? ""
                major = (data["major"] as? String) ?? ""
                if let subjects = data["subjects"] as? [String] {
                    subjectsCSV = subjects.joined(separator: ", ")
                }
                currentAvatarURL = data["avatarURL"] as? String
            }
        } catch {
            // Prefill failing is non-fatal; keep form empty.
        }
    }

    private func save() async {
        // Updates Firestore with current form data and dismisses view on success
        isSaving = true
        defer { isSaving = false }
        do {
            let subjects = subjectsCSV
                .split(separator: ",")
                .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
                .filter { !$0.isEmpty }

            try await UserRepository.updateMyProfile(
                university: university,
                major: major,
                subjects: subjects
            )
            dismiss()
        } catch {
            errorText = error.localizedDescription // Show error on failure
        }
    }
    private struct Chip: View {
        let text: String
        var body: some View {
            Text(text)
                .font(.caption)
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(Color(.tertiarySystemFill))
                .clipShape(Capsule())
        }
    }
}

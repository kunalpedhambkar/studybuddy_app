// This view displays detailed information for a selected study buddy profile
// and allows the user to start a chat or propose a session.

import SwiftUI
import FirebaseAuth


// ProfileDetailView shows buddy details like name, university, subjects, study style, and offers chat/session actions.
struct ProfileDetailView: View {
    let profile: StudentProfile
    @State private var startChat = false
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ScrollView {
            VStack(spacing: 24) {

                Text("Suggested Buddies")
                    .font(.headline)
                    .foregroundStyle(.secondary)
                    .padding(.top, 4)


                // Avatar display section
                ZStack {
                    Circle().fill(Color(.systemGray6)).frame(width: 128, height: 128)
                    Image(systemName: profile.avatarSystemImage)
                        .font(.system(size: 56))
                }


                VStack(spacing: 8) {
                    Text(profile.name)
                        .font(.title).bold()
                        .multilineTextAlignment(.center)

                    Text("\(profile.university) · \(profile.major)")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)

                    // Show match score if available
                    if let score = profile.matchScore {
                        Text("Match Score: \(score)%")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                }
                .padding(.horizontal, 20)


                // Subjects section
                SectionHeader("Subjects")
                TagFlowLayout(spacing: 10) {
                    ForEach(profile.subjects, id: \.self) { s in
                        Pill(text: s)
                    }
                }
                .padding(.horizontal, 16)

                // Availability section if available
                if !profile.availability.isEmpty {
                    SectionHeader("Availability")
                    TagFlowLayout(spacing: 10) {
                        ForEach(profile.availability, id: \.self) { slot in
                            Pill(text: slot)
                        }
                    }
                    .padding(.horizontal, 16)
                }

                // Study style/goals section if provided
                if let style = profile.studyStyle {
                    SectionHeader("Study Style / Goals")
                    Text(style)
                        .font(.body)
                        .foregroundStyle(.primary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal, 16)
                }

                VStack(spacing: 12) {
                    // Hidden navigation link for chat navigation
                    NavigationLink(isActive: $startChat) {
                        ChatThreadView(with: profile)
                    } label: {
                        EmptyView()
                    }.hidden()

                    // "Start Chat" button: initiates chat with the buddy
                    Button {
                        startChat = true
                    } label: {
                        Text("Start Chat")
                            .font(.headline)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .foregroundStyle(.white)
                            .background(AppColor.accent)
                            .clipShape(RoundedRectangle(cornerRadius: 14))
                    }

                    // "Propose Session" button: allows user to propose a study session
                    Button {

                    } label: {
                        Text("Propose Session")
                            .font(.headline)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .foregroundStyle(.primary)
                            .background(Color(.systemGray5))
                            .clipShape(RoundedRectangle(cornerRadius: 14))
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 8)

                Spacer(minLength: 24)
            }
            .padding(.bottom, 24)
        }
        .navigationTitle("Profile")
        .navigationBarTitleDisplayMode(.inline)
    }
}


private struct SectionHeader: View {
    let title: String
    init(_ t: String) { self.title = t }
    var body: some View {
        Text(title)
            .font(.title3).bold()
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 16)
    }
}


private struct Pill: View {
    let text: String
    var body: some View {
        Text(text)
            .font(.subheadline)
            .padding(.horizontal, 14)
            .padding(.vertical, 8)
            .background(Capsule().fill(Color(.systemGray6)))
    }
}


// ChatThreadView generates a unique thread ID for the chat and connects to the chat host view.
struct ChatThreadView: View {
    let with: StudentProfile

    // Generates a thread ID based on both user IDs, sorted to ensure consistency.
    private func generateThreadIdStatic(otherUserId: String) -> String? {
        guard let myId = Auth.auth().currentUser?.uid else { return nil }
        return [myId, otherUserId].sorted().joined(separator: "_")
    }

    var body: some View {
        // If a thread ID can be generated, show the chat host view.
        if let threadId = generateThreadIdStatic(otherUserId: with.id.uuidString) {
            ChatHostView(
                threadId: threadId,
                peerUid: with.id.uuidString,
                peerName: with.name,
                peerAvatarURL: nil
            )
        } else {
            // Show error if unable to start chat.
            VStack(spacing: 12) {
                Text("Unable to start chat for this user.")
                    .font(.headline)
                Text("Please ensure you're signed in and the profile has a valid user id.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }
}


//  Created by Kunal Rajesh Pedhambkar on 16/10/2025.
//
// This SwiftUI view allows users to start a new chat by listing other users from the same university.

import SwiftUI
import FirebaseAuth
import FirebaseFirestore

struct StartNewChatView: View {
    @Environment(\.dismiss) private var dismiss
    
    @State private var users: [ChatPeer] = []
    @State private var isLoading = true
    @State private var searchText = ""
    @State private var errorMessage: String?
    @State private var selectedPeer: ChatPeer?
    @State private var isCreatingThread = false
    
    var filteredUsers: [ChatPeer] {
        if searchText.isEmpty { return users }
        return users.filter { peer in
            peer.displayName.localizedCaseInsensitiveContains(searchText) ||
            peer.email.localizedCaseInsensitiveContains(searchText)
        }
    }
    
    var body: some View {
        NavigationStack {
            ZStack {
                if isLoading {
                    ProgressView("Loading users...")
                }
                else if let error = errorMessage {
                    VStack(spacing: 16) {
                        Image(systemName: "exclamationmark.triangle")
                            .font(.system(size: 50))
                            .foregroundColor(.orange)
                        Text("Error")
                            .font(.headline)
                        Text(error)
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                            .multilineTextAlignment(.center)
                        Button("Retry") {
                            loadUsers()
                        }
                        .buttonStyle(.bordered)
                    }
                    .padding()
                }
                else if users.isEmpty {
                    VStack(spacing: 16) {
                        Image(systemName: "person.2.slash")
                            .font(.system(size: 50))
                            .foregroundColor(.gray)
                        Text("No Users Found")
                            .font(.headline)
                        Text("No other users from your university are available.")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                            .multilineTextAlignment(.center)
                    }
                    .padding()
                }
                else {
                    List(filteredUsers) { peer in
                        UserRowView(user: peer.profile)
                            .contentShape(Rectangle())
                            .onTapGesture {
                                Task {
                                    await createOrOpenChat(with: peer)
                                }
                            }
                    }
                    .searchable(text: $searchText, prompt: "Search users")
                }
                
                // Show loading overlay when creating thread
                if isCreatingThread {
                    Color.black.opacity(0.3)
                        .ignoresSafeArea()
                    ProgressView("Opening chat...")
                        .padding()
                        .background(Color(.systemBackground))
                        .cornerRadius(10)
                }
            }
            .navigationTitle("New Chat")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
            }
            // Navigate to chat when peer is selected
            .navigationDestination(item: $selectedPeer) { peer in
                if let threadId = generateThreadId(with: peer.id) {
                    ChatHostView(
                        threadId: threadId,
                        peerUid: peer.id,
                        peerName: peer.displayName,
                        peerAvatarURL: peer.avatarURL
                    )
                }
            }
        }
        .onAppear {
            loadUsers()
        }
    }
    
    private func loadUsers() {
        guard let currentUser = Auth.auth().currentUser else {
            errorMessage = "Not authenticated"
            isLoading = false
            return
        }
        
        isLoading = true
        errorMessage = nil
        
        let db = Firestore.firestore()
        
        // Get current user's university from profiles collection
        db.collection("profiles").document(currentUser.uid).getDocument { snapshot, error in
            if let error = error {
                self.errorMessage = "Failed to load your profile: \(error.localizedDescription)"
                self.isLoading = false
                return
            }
            
            guard let data = snapshot?.data(),
                  let currentUserUniversity = data["university"] as? String else {
                self.errorMessage = "Your university information is missing"
                self.isLoading = false
                return
            }
            
            // Query users from the same university
            db.collection("profiles")
                .whereField("university", isEqualTo: currentUserUniversity)
                .getDocuments { querySnapshot, error in
                    self.isLoading = false
                    
                    if let error = error {
                        self.errorMessage = "Failed to load users: \(error.localizedDescription)"
                        return
                    }
                    
                    guard let documents = querySnapshot?.documents else {
                        self.users = []
                        return
                    }
                    
                    self.users = documents.compactMap { doc -> ChatPeer? in
                        if doc.documentID == currentUser.uid { return nil }
                        if let profile = try? doc.data(as: AppUserProfile.self) {
                            return ChatPeer(id: doc.documentID, profile: profile)
                        }
                        return nil
                    }
                    .sorted { lhs, rhs in
                        lhs.displayName < rhs.displayName
                    }
                }
        }
    }
    
    private func createOrOpenChat(with peer: ChatPeer) async {
        guard let currentUserId = Auth.auth().currentUser?.uid,
              let threadId = generateThreadId(with: peer.id) else {
            return
        }
        
        isCreatingThread = true
        
        let db = Firestore.firestore()
        let threadRef = db.collection("threads").document(threadId)
        
        do {
            let snapshot = try await threadRef.getDocument()
            
            if !snapshot.exists {
                // Create new thread with consistent field names
                let threadData: [String: Any] = [
                    "participants": [currentUserId, peer.id],
                    "participantNames": [
                        currentUserId: Auth.auth().currentUser?.displayName ?? "Me",
                        peer.id: peer.displayName
                    ],
                    "createdAt": FieldValue.serverTimestamp(),
                    "updatedAt": FieldValue.serverTimestamp(),
                    "lastMessage": "",
                    "lastSenderId": "",
                    "unreadByUid": [currentUserId: 0, peer.id: 0]
                ]
                
                try await threadRef.setData(threadData)
            }
            
            isCreatingThread = false
            
            // Navigate by setting selectedPeer
            selectedPeer = peer
            
        } catch {
            isCreatingThread = false
            errorMessage = "Failed to create chat: \(error.localizedDescription)"
        }
    }
    
    private func generateThreadId(with otherUserId: String) -> String? {
        guard let currentUserId = Auth.auth().currentUser?.uid else { return nil }
        let ids = [currentUserId, otherUserId].sorted()
        return ids.joined(separator: "_")
    }
}
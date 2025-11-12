//  This ViewModel manages chat functionality including sending and receiving messages via Firestore in real time.

import Foundation
import FirebaseAuth
import FirebaseFirestore

@MainActor
final class ChatViewModel: ObservableObject {
    // Represents the chat partner’s profile
    let peer: StudentProfile
    
    // Holds all messages for the chat thread
    @Published var messages: [ChatMessage]
    
    // Stores the current unsent message text
    @Published var draft: String = ""

    private let db = Firestore.firestore()
    private var listener: ListenerRegistration?

    private var currentUserId: String {
        Auth.auth().currentUser?.uid ?? "me"
    }

    // Generates a stable unique thread ID by sorting both user IDs
    private var threadId: String {
        let a = currentUserId
        let b = peer.id.uuidString
        return [a, b].sorted().joined(separator: "_")
    }

    // References the Firestore subcollection for chat messages
    private var messagesRef: CollectionReference {
        db.collection("threads").document(threadId).collection("messages")
    }

    // Initializes with the chat partner and an initial seed of messages
    init(peer: StudentProfile, seed: [ChatMessage]) {
        self.peer = peer
        self.messages = seed
    }

    // Constructs a message payload and sends it to Firestore
    func send() {
        let t = draft.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !t.isEmpty else { return }
        draft = ""

        let payload: [String: Any] = [
            "senderId": currentUserId,
            "text": t,
            "sentAt": FieldValue.serverTimestamp()
        ]

        messagesRef.addDocument(data: payload) { error in
            if let error = error {
                print("⚠️ Failed to send message:", error.localizedDescription)
            }
        }
    }

    // Attaches a Firestore snapshot listener to stream messages in real time and update the UI
    func load() async {
        // Avoid attaching multiple listeners
        guard listener == nil else { return }

        listener = messagesRef
            .order(by: "sentAt", descending: false)
            .addSnapshotListener { [weak self] snapshot, error in
                guard let self = self else { return }
                if let error = error {
                    print("⚠️ Chat listener error:", error.localizedDescription)
                    return
                }
                guard let docs = snapshot?.documents else { return }

                let mapped: [ChatMessage] = docs.compactMap { doc in
                    let data = doc.data()
                    let senderId = data["senderId"] as? String ?? "system"
                    let text = data["text"] as? String ?? ""

                    // sentAt may be missing while server timestamp resolves
                    let stamp = data["sentAt"] as? Timestamp
                    let date = stamp?.dateValue() ?? Date()

                    return ChatMessage(senderId: senderId, text: text, sentAt: date)
                }

                // Publish to UI
                self.messages = mapped
            }
    }
    
    // Removes the listener to prevent memory leaks
    deinit {
        listener?.remove()
    }
}

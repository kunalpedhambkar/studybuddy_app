// This struct converts Firestore chat documents into MessageKit message objects.

import FirebaseFirestore
import MessageKit

struct ChatDTO {
    let id: String                 // Unique identifier for the chat message
    let senderId: String           // Identifier of the message sender
    let senderName: String         // Display name of the sender
    let text: String?              // Optional text content of the message
    let imageURL: String?          // Optional URL string for an image message
    let createdAt: Date            // Timestamp when the message was created

    init?(doc: DocumentSnapshot) {
        // Parse Firestore document data into ChatDTO properties
        guard let d = doc.data() else { return nil }
        self.id = doc.documentID
        self.senderId = d["senderId"] as? String ?? ""
        self.senderName = d["senderName"] as? String ?? "Unknown"
        self.text = d["text"] as? String
        self.imageURL = d["imageURL"] as? String
        self.createdAt = (d["createdAt"] as? Timestamp)?.dateValue() ?? Date()
    }

    func toMKMessage() -> MKMessage {
        // Create MKSender representing the sender information
        let sender = MKSender(senderId: senderId, displayName: senderName)
        
        // Convert ChatDTO into a MessageKit message object,
        // handling text messages and image messages appropriately.
        if let t = text {
            return MKMessage(messageId: id, sentDate: createdAt, kind: MKMap.kind(text: t), sender: sender)
        } else if let s = imageURL, let url = URL(string: s) {
            return MKMessage(messageId: id, sentDate: createdAt, kind: MKMap.kind(photoURL: url), sender: sender)
        } else {
            // Return an empty text message if no content is available
            return MKMessage(messageId: id, sentDate: createdAt, kind: .text(""), sender: sender)
        }
    }
}

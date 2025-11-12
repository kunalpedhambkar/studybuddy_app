// This view controller manages real-time chat messages, including text and image sending,
// using Firebase Firestore and MessageKit.

import UIKit
import MessageKit
import InputBarAccessoryView
import FirebaseAuth
import FirebaseFirestore
import FirebaseStorage

// NOTE: MKSender, MKMessage, ChatDTO, and MKMap are assumed to be defined
// correctly in their respective files and available via implicit import.

final class ChatViewController: MessagesViewController {

    private let threadId: String  // Unique ID for the chat thread
    private let peerUid: String   // UID of the chat peer
    private let peerName: String  // Display name of the chat peer
    private var listener: ListenerRegistration?  // Firestore listener for real-time updates
    private var messages: [MKMessage] = []  // Array holding current chat messages

    init(threadId: String, peerUid: String, peerName: String) {
        self.threadId = threadId
        self.peerUid = peerUid
        self.peerName = peerName
        super.init(nibName: nil, bundle: nil)
        title = peerName
    }
    required init?(coder: NSCoder) { fatalError() }

    private func getCurrentSender() -> MKSender {
        let u = Auth.auth().currentUser
        return MKSender(senderId: u?.uid ?? "anon", displayName: u?.displayName ?? "Me")
    }

    override func viewDidLoad() {
        super.viewDidLoad()

        // Setup delegates for MessageKit components
        messagesCollectionView.messagesDataSource = self
        messagesCollectionView.messagesLayoutDelegate = self
        messagesCollectionView.messagesDisplayDelegate = self

        // Configure input bar and hide right stack view
        let bar = InputBarAccessoryView()
        bar.delegate = self
        messageInputBar = bar
        messageInputBar.setRightStackViewWidthConstant(to: 0, animated: false)

        // Enable interactive keyboard dismissal
        messagesCollectionView.keyboardDismissMode = .interactive

        // Hide tab bar while chatting
        self.tabBarController?.tabBar.isHidden = true

        // Start listening for new messages
        listen()
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        self.tabBarController?.tabBar.isHidden = false
    }

    deinit { listener?.remove() }

    // Listen for new messages in Firestore and update UI in real time
    private func listen() {
        let ref = Firestore.firestore()
            .collection("threads").document(threadId)
            .collection("messages")
            .order(by: "createdAt", descending: false)

        listener = ref.addSnapshotListener { [weak self] snap, error in
            guard let self, let docs = snap?.documents, error == nil else { return }
            
            // Map Firestore documents to MKMessage objects
            self.messages = docs.compactMap { ChatDTO(doc: $0)?.toMKMessage() }
            
            // Reload messages and scroll to last
            self.messagesCollectionView.reloadData()
            self.messagesCollectionView.scrollToLastItem(animated: true)
        }
    }

    // Send a text message using Firestore batch write
    private func send(text: String) {
        guard let u = Auth.auth().currentUser else { return }
        let db = Firestore.firestore()
        let threadRef = db.collection("threads").document(threadId)
        let msgRef = threadRef.collection("messages").document()

        let now = FieldValue.serverTimestamp()
        let threadDoc: [String: Any] = [
            "participants": [u.uid, peerUid],
            "participantNames": [
                u.uid: (u.displayName ?? "Me"),
                peerUid: peerName
            ],
            "createdAt": now,
            "updatedAt": now,
            "lastMessage": text,
            "lastSenderId": u.uid
        ]
        let messageDoc: [String: Any] = [
            "senderId": u.uid,
            "senderName": u.displayName ?? "Me",
            "text": text,
            "kind": "text",
            "createdAt": now
        ]

        let batch = db.batch()
        batch.setData(threadDoc, forDocument: threadRef, merge: true)
        batch.setData(messageDoc, forDocument: msgRef)
        batch.commit { error in
            if let error = error {
                print("[ChatVC] send text error: \(error)")
            }
        }
    }

    // Send a photo message by uploading image to Firebase Storage and saving metadata in Firestore
    private func send(image: UIImage) async {
        guard let data = image.jpegData(compressionQuality: 0.85),
              let u = Auth.auth().currentUser else { return }
        let path = "chat/\(threadId)/\(UUID().uuidString).jpg"
        do {
            let ref = Storage.storage().reference(withPath: path)
            _ = try await ref.putDataAsync(data)
            let url = try await ref.downloadURL()

            let db = Firestore.firestore()
            let threadRef = db.collection("threads").document(threadId)
            let msgRef = threadRef.collection("messages").document()
            let now = FieldValue.serverTimestamp()

            let threadDoc: [String: Any] = [
                "participants": [u.uid, peerUid],
                "participantNames": [
                    u.uid: (u.displayName ?? "Me"),
                    peerUid: peerName
                ],
                "createdAt": now,
                "updatedAt": now,
                "lastMessage": "[photo]",
                "lastSenderId": u.uid
            ]
            let messageDoc: [String: Any] = [
                "senderId": u.uid,
                "senderName": u.displayName ?? "Me",
                "imageURL": url.absoluteString,
                "kind": "photo",
                "createdAt": now
            ]

            let batch = db.batch()
            batch.setData(threadDoc, forDocument: threadRef, merge: true)
            batch.setData(messageDoc, forDocument: msgRef)
            try await batch.commit()
        } catch {
            print("[ChatVC] photo send error: \(error.localizedDescription)")
        }
    }
}

// ---

// MARK: - MessagesDataSource
// Handles providing message data to MessageKit views
extension ChatViewController: MessagesDataSource {
    
    var currentSender: SenderType {
        let u = Auth.auth().currentUser
        return MKSender(senderId: u?.uid ?? "anon", displayName: u?.displayName ?? "Me")
    }

    func numberOfSections(in messagesCollectionView: MessagesCollectionView) -> Int {
        messages.count
    }
    
    func messageForItem(at indexPath: IndexPath, in messagesCollectionView: MessagesCollectionView) -> MessageType {
        messages[indexPath.section]
    }

    func cellTopLabelAttributedText(for message: MessageType, at indexPath: IndexPath) -> NSAttributedString? { nil }

    func cellBottomLabelAttributedText(for message: MessageType, at indexPath: IndexPath) -> NSAttributedString? { nil }

    func messageTopLabelAttributedText(for message: MessageType, at indexPath: IndexPath) -> NSAttributedString? { nil }

    func messageBottomLabelAttributedText(for message: MessageType, at indexPath: IndexPath) -> NSAttributedString? { nil }
}

// ---

// MARK: - MessagesLayoutDelegate
// Manages layout sizing for message components
extension ChatViewController: MessagesLayoutDelegate {
    func cellTopLabelHeight(for message: MessageType, at indexPath: IndexPath, in messagesCollectionView: MessagesCollectionView) -> CGFloat { 0 }

    func messageTopLabelHeight(for message: MessageType, at indexPath: IndexPath, in messagesCollectionView: MessagesCollectionView) -> CGFloat { 0 }

    func messageBottomLabelHeight(for message: MessageType, at indexPath: IndexPath, in messagesCollectionView: MessagesCollectionView) -> CGFloat { 0 }
}

// ---

// MARK: - MessagesDisplayDelegate
// Configures the visual appearance of message cells, including avatars
extension ChatViewController: MessagesDisplayDelegate {
    func configureAvatarView(_ avatarView: AvatarView, for message: MessageType, at indexPath: IndexPath, in messagesCollectionView: MessagesCollectionView) {
        let initials = String(message.sender.displayName.prefix(2))
        let avatar = Avatar(initials: initials)
        avatarView.set(avatar: avatar)
    }
}

// ---

// MARK: - InputBarAccessoryViewDelegate
// Handles input bar events such as sending text messages
extension ChatViewController: InputBarAccessoryViewDelegate {
    func inputBar(_ inputBar: InputBarAccessoryView, didPressSendButtonWith text: String) {
        let t = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !t.isEmpty else { return }
        send(text: t)
        inputBar.inputTextView.text = nil
    }
}

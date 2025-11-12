// ChatHostView.swift
// This file defines the SwiftUI-to-UIKit bridge for displaying chat messages using MessageKit inside a SwiftUI view.

import SwiftUI
import MessageKit
import FirebaseAuth
import UIKit

// ChatHostView wraps a UIKit MessagesViewController for use in SwiftUI navigation.
struct ChatHostView: View, Identifiable {
    // Unique identifier for this chat host view instance
    let id = UUID()
    // The thread ID representing the chat conversation
    let threadId: String
    // The user ID of the chat peer
    let peerUid: String
    // The display name of the chat peer
    let peerName: String
    // The URL for the chat peer's avatar image
    let peerAvatarURL: URL?

    var body: some View {
        ChatViewControllerRepresentable(
            peerUid: peerUid,
            peerName: peerName,
            peerAvatarURL: peerAvatarURL,
            threadId: threadId
        )
        .ignoresSafeArea(.keyboard, edges: .bottom)
        .navigationTitle(peerName)
        .navigationBarTitleDisplayMode(.inline)
    }
}

// ChatViewControllerRepresentable conforms to UIViewControllerRepresentable to bridge SwiftUI and UIKit.
struct ChatViewControllerRepresentable: UIViewControllerRepresentable {
    typealias UIViewControllerType = MessagesViewController
    // The user ID of the chat peer
    let peerUid: String
    // The display name of the chat peer
    let peerName: String
    // The URL for the chat peer's avatar image
    let peerAvatarURL: URL?
    // The thread ID representing the chat conversation
    let threadId: String

    // Creates and configures the MessagesViewController instance for the chat UI
    func makeUIViewController(context: Context) -> MessagesViewController {
        // Create a new MessageKit controller instance for chat UI
        let vc = MessagesViewController()
        // Show the peer's name in the navigation bar
        vc.title = peerName
        vc.navigationItem.title = peerName
        return vc
    }

    // Ensures UI updates when the peer name changes
    func updateUIViewController(_ uiViewController: MessagesViewController, context: Context) {
        if uiViewController.title != peerName {
            uiViewController.title = peerName
            uiViewController.navigationItem.title = peerName
        }
    }
}

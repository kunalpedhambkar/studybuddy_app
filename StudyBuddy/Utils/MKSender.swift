// This file defines custom types conforming to MessageKit protocols for chat messages, media items, and senders.

import MessageKit
import UIKit

// Represents a chat message sender.
struct MKSender: SenderType {
    let senderId: String           // Unique identifier for the sender
    let displayName: String        // Display name of the sender
}

// Defines the media content (image, URL, placeholder, and size) used in photo messages.
struct MKMediaItem: MediaItem {
    let url: URL?                  // URL of the media item
    let image: UIImage?            // Image object, nil if only URL is used
    let placeholderImage: UIImage  // Placeholder image shown while loading
    let size: CGSize               // Size of the media item
    
    // Initializes the media item with a URL and default placeholder.
    init(url: URL?) {
        self.url = url
        self.image = nil           // Sets the image to nil because only the URL is being used initially
        self.placeholderImage = UIImage(systemName: "photo") ?? UIImage()
        self.size = CGSize(width: 240, height: 240)
    }
}

// Represents a chat message with metadata like sender, date, and message kind.
struct MKMessage: MessageType {
    let messageId: String          // Unique identifier for the message
    let sentDate: Date             // Date when the message was sent
    let kind: MessageKind          // The kind of message (text, photo, etc.)
    let sender: SenderType         // The sender of the message
}

// Provides helper functions to easily create MessageKind objects for text and photo messages.
enum MKMap {
    static func kind(text: String) -> MessageKind { .text(text) }
    static func kind(photoURL: URL) -> MessageKind { .photo(MKMediaItem(url: photoURL)) }
}

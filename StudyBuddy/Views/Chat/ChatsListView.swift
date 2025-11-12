// This SwiftUI view displays a list of chat threads and allows navigation to individual chat screens.

import SwiftUI
import FirebaseAuth

struct ChatsListView: View {
    // ViewModel managing chat threads data
    @StateObject private var vm = ChatsListViewModel()
    // Holds the thread selected for navigation to chat detail
    @State private var pushThread: ThreadRow?

    var body: some View {
        NavigationStack {
            Group {
                // Show placeholder view when there are no chat threads
                if vm.threads.isEmpty {
                    ContentUnavailableView("No Chats Yet",
                                           systemImage: "bubble.left.and.bubble.right",
                                           description: Text("Start a conversation from a profile or your buddies list."))
                } else {
                    // List of chat threads
                    List(vm.threads) { row in
                        Button {
                            // Set selected thread to trigger navigation
                            pushThread = row
                        } label: {
                            // Render each chat row with avatar, name, last message, and unread count
                            HStack(spacing: 12) {
                                AvatarThumb(url: row.peerAvatarURL, name: row.peerName)
                                VStack(alignment: .leading, spacing: 2) {
                                    HStack {
                                        Text(row.peerName).font(.headline)
                                        Spacer()
                                        if let d = row.lastAt {
                                            Text(Self.timeString(d))
                                                .font(.caption)
                                                .foregroundStyle(.secondary)
                                        }
                                    }
                                    Text(row.lastText.isEmpty ? "Say hi 👋" : row.lastText)
                                        .font(.subheadline)
                                        .foregroundStyle(.secondary)
                                        .lineLimit(1)
                                }
                                if row.unread > 0 {
                                    Text("\(row.unread)")
                                        .font(.caption2).bold()
                                        .padding(6)
                                        .background(Color.red.opacity(0.9))
                                        .foregroundStyle(.white)
                                        .clipShape(Circle())
                                }
                            }
                            .contentShape(Rectangle())
                        }
                    }
                    .listStyle(.plain)
                }
            }
            .navigationTitle("Chats")
            // Start fetching chat threads when view appears
            .onAppear { vm.start() }
            // Stop fetching when view disappears
            .onDisappear { vm.stop() }
            // Navigate to chat detail view when a thread is selected
            .navigationDestination(item: $pushThread) { row in
                ChatHostView(threadId: row.id,
                             peerUid: row.peerUid,
                             peerName: row.peerName,
                             peerAvatarURL: row.peerAvatarURL)
                    .navigationTitle(row.peerName)
                    .navigationBarTitleDisplayMode(.inline)
            }
        }
    }

    // Formats the date of the last message for display in the chat list
    private static func timeString(_ date: Date) -> String {
        let f = DateFormatter()
        f.dateStyle = .short; f.timeStyle = .short
        return f.string(from: date)
    }
}

// Displays a circular avatar image or a placeholder with the initial if no image exists
private struct AvatarThumb: View {
    let url: URL?
    let name: String
    var body: some View {
        Group {
            if let url { AsyncImage(url: url) { img in
                img.resizable().scaledToFill()
            } placeholder: {
                Color.gray.opacity(0.2)
            }}
            else {
                // Placeholder circle with initial letter
                ZStack {
                    Circle().fill(Color.gray.opacity(0.15))
                    Text(String(name.prefix(1))).font(.headline)
                }
            }
        }
        .frame(width: 44, height: 44)
        .clipShape(Circle())
    }
}

// View with toolbar button to start a new chat, presenting a modal sheet
struct ChatListWithNewChatButton: View {
    @State private var showNewChatView = false
    
    var body: some View {
        NavigationView {
            VStack {
                // Placeholder text for existing chat threads
                Text("Your existing chat threads")
                
                Spacer()
            }
            .navigationTitle("Chats")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button {
                        // Show modal sheet to start a new chat
                        showNewChatView = true
                    } label: {
                        Image(systemName: "square.and.pencil")
                    }
                }
            }
            .sheet(isPresented: $showNewChatView) {
                StartNewChatView()
            }
        }
    }
}

// This file defines the chat interface in SwiftUI, displaying messages, avatars, and input for sending chat messages.
import SwiftUI

// Enum to identify chat participants and their display info (name/avatar)
enum ChatSide: Hashable {
    case me(name: String, avatar: String)
    case buddy(name: String, avatar: String)

    var isMe: Bool { if case .me = self { return true } else { return false } }
    var name: String { switch self { case .me(let n,_), .buddy(let n,_): return n } }
    var avatarSymbol: String { switch self { case .me(_, let a), .buddy(_, let a): return a } }
}

// Sets up the chat layout, including message list and input bar
struct ChatView: View {
    let buddy: StudentProfile
    let meSide: ChatSide
    let buddySide: ChatSide
    @StateObject private var vm: ChatViewModel

    init(buddy: StudentProfile) {
        self.buddy = buddy
        self.meSide = .me(name: "You", avatar: "person.crop.circle.fill")
        self.buddySide = .buddy(name: buddy.name, avatar: buddy.avatarSystemImage)
        _vm = StateObject(wrappedValue: ChatViewModel(peer: buddy, seed: []))
    }

    var body: some View {
        VStack(spacing: 0) {
            MessagesList(messages: vm.messages, me: meSide, buddy: buddySide) // List of chat messages
            InputBar(text: $vm.draft, onSend: { vm.send() }) // Input field and send button
                .background(.ultraThinMaterial)
                .safeAreaPadding(.bottom, 4)
        }
        .navigationTitle(buddy.name)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) { Button { } label: { Image(systemName: "info.circle") } }
        }
        .background(Color(.systemBackground))
        .task { await vm.load() } // Asynchronously loads chat messages when the view appears
    }
}

// Displays the scrollable list of messages in the chat
private struct MessagesList: View {
    let messages: [ChatMessage]
    let me: ChatSide
    let buddy: ChatSide

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(spacing: 18) {
                    ForEach(messages) { msg in
                        let isMine = msg.senderId == "me"
                        MessageRow(
                            message: msg,
                            isMe: isMine,
                            name: isMine ? me.name : buddy.name,
                            avatarSymbol: isMine ? me.avatarSymbol : buddy.avatarSymbol
                        ) // Render each message row
                        .id(msg.id)
                        .transition(.move(edge: isMine ? .trailing : .leading).combined(with: .opacity))
                    }
                }
                .padding(.vertical, 12)
                .padding(.horizontal, 12)
            }
            .onChange(of: messages.count) { _ in scrollToBottom(proxy) }
            .onAppear { scrollToBottom(proxy) }
        }
    }

    private func scrollToBottom(_ proxy: ScrollViewProxy) {
        guard let last = messages.last else { return }
        DispatchQueue.main.async {
            withAnimation(.easeOut(duration: 0.25)) { proxy.scrollTo(last.id, anchor: .bottom) }
        }
    }
}

// Renders a single chat message row, including avatar and bubble
private struct MessageRow: View {
    let message: ChatMessage
    let isMe: Bool
    let name: String
    let avatarSymbol: String

    var body: some View {
        VStack(alignment: isMe ? .trailing : .leading, spacing: 6) {
            Text(name)
                .font(.footnote)
                .foregroundStyle(.secondary)
                .padding(isMe ? .trailing : .leading, 52)

            HStack(alignment: .bottom, spacing: 8) {
                if !isMe { Avatar(symbol: avatarSymbol) } // Show buddy's avatar
                Bubble(text: message.text, isMe: isMe)    // Message bubble
                if isMe { Avatar(symbol: avatarSymbol) }  // Show user's avatar
            }
        }
        .frame(maxWidth: .infinity, alignment: isMe ? .trailing : .leading)
        .padding(isMe ? .trailing : .leading, 8)
    }
}

// Displays a circular avatar symbol
private struct Avatar: View {
    let symbol: String
    var body: some View {
        ZStack {
            Circle().fill(Color(.systemGray6))
            Image(systemName: symbol).font(.system(size: 16))
        }
        .frame(width: 28, height: 28)
        .accessibilityHidden(true)
    }
}

// Renders a message bubble with text
private struct Bubble: View {
    let text: String
    let isMe: Bool

    var body: some View {
        Text(text)
            .font(.body)
            .foregroundStyle(isMe ? .white : .primary)
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .background(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(isMe ? Color.blue : Color(.systemGray5))
            )
            .frame(maxWidth: 280, alignment: isMe ? .trailing : .leading)
            .accessibilityLabel(text)
    }
}

// Input bar for composing and sending messages
private struct InputBar: View {
    @Binding var text: String
    var onSend: () -> Void
    @FocusState private var focused: Bool

    var body: some View {
        HStack(spacing: 10) {
            HStack(spacing: 10) {
                Image(systemName: "paperclip").foregroundStyle(.secondary)

                TextField("Type a message...", text: $text, axis: .vertical)
                    .focused($focused)
                    .textFieldStyle(.plain)
                    .lineLimit(1...4)
                    .submitLabel(.send)
                    .onSubmit { onSend() }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
            .background(RoundedRectangle(cornerRadius: 14).fill(Color(.systemGray6)))

            Button(action: onSend) {
                Image(systemName: "paperplane.fill")
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(.white)
                    .padding(12)
                    .background(Circle().fill(Color.blue))
            }
            .buttonStyle(.plain)
            .disabled(text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            .accessibilityLabel("Send message")
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
    }
}

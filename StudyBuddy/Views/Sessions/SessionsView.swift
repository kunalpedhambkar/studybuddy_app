// This SwiftUI view displays a list of upcoming study sessions, allows users to schedule new ones, and edit existing sessions.

import SwiftUI

struct SessionsView: View {
    @EnvironmentObject private var home: HomeViewModel // Access shared home view model
    @Environment(\.openURL) private var openURL // Environment to open URLs
    @State private var isEditing: Bool = false // Flag to show edit sheet
    @State private var editingDocId: String = "" // Document ID for the session being edited
    @State private var editingSession: StudySession? = nil // Session being edited
    @State private var showEdit = false // Unused, possibly for future use
    
    // Prepare session details for editing
    private func startEdit(_ session: StudySession, id: String) {
        editingSession = session
        editingDocId = id
        showEdit = true
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                // Display scheduled sessions if any exist, with edit options
                if !home.scheduledSessions.isEmpty {
                    HStack {
                        Text("Scheduled Sessions")
                            .font(.headline)
                        Spacer()
                    }
                    .padding(.horizontal, 16)

                    let sessions = home.scheduledSessions
                    let docIds = home.scheduledSessionDocIds

                    VStack(spacing: 12) {
                        ForEach(sessions, id: \.id) { s in
                            let idx = sessions.firstIndex(where: { $0.id == s.id }) ?? 0
                            let docId = (idx < docIds.count) ? docIds[idx] : ""
                            SessionCard(session: s) {
                                editingDocId = docId
                                editingSession = s
                                isEditing = true
                            }
                            .contentShape(Rectangle())
                            .onTapGesture {
                                editingDocId = docId
                                editingSession = s
                                isEditing = true
                            }
                            .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                                Button {
                                    editingDocId = docId
                                    editingSession = s
                                    isEditing = true
                                } label: {
                                    Label("Edit", systemImage: "pencil")
                                }
                                .tint(.blue)
                            }
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.bottom, 8)
                }

                // NavigationLink to NewSessionView for scheduling a new session
                NavigationLink {
                    NewSessionView()
                } label: {
                    HStack(spacing: 10) {
                        Image(systemName: "plus.circle.fill")
                        Text("Schedule New Session")
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                    .background(Color(.systemGray6))
                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .padding(.horizontal, 16)
                }
                .buttonStyle(.plain)
            }
            .padding(.vertical, 16)
        }
        .navigationTitle("Sessions")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                // Toolbar button to create a new session
                NavigationLink {
                    NewSessionView()
                } label: {
                    Image(systemName: "plus.circle.fill")
                }
            }
        }
        // Start Firestore listener for sessions when view appears
        .task {
            Task {
                home.startSessionsListener()
            }
        }
        // Stop Firestore listener when view disappears
        .onDisappear {
            Task {
                home.stopSessionsListener()
            }
        }
        // Present edit sheet when a session is selected for editing
        .sheet(isPresented: $isEditing) {
            if let s = editingSession {
                EditSessionSheet(docId: editingDocId, session: s)
            }
        }
    }
}

private struct SessionCard: View {
    let session: StudySession
    var onEdit: (() -> Void)? = nil
    @Environment(\.openURL) private var openURL

    var body: some View {
        // Layout with session info on left, large icon on right
        HStack(alignment: .center, spacing: 16) {
            VStack(alignment: .leading, spacing: 16) {
                HStack(spacing: 16) {
                    Image(systemName: session.illustrationSystemImage)
                        .foregroundStyle(.secondary)
                    Text(session.title)
                        .font(.headline)
                        .lineLimit(1)
                }
                Text("\(session.time) • \(session.location)")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                // Join button opens session URL or default meet URL
                Button("Join") {
                    let url = session.joinURL ?? URL(string: "https://meet.google.com")!
                    openURL(url)
                }
                .buttonStyle(.borderedProminent)
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                .controlSize(.regular)
            }
            Spacer()
            Image(systemName: session.illustrationSystemImage)
                .font(.system(size: 52, weight: .semibold))
                .foregroundStyle(.secondary)
                .frame(width: 88, height: 88)
        }
        .padding(20)
        .frame(maxWidth: .infinity, minHeight: 175, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .fill(Color(.systemGray6))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .strokeBorder(Color.black.opacity(0.06))
        )
        .shadow(color: Color.black.opacity(0.07), radius: 8, x: 0, y: 3)
        .padding(.horizontal, 16)
        // Context menu to trigger edit action
        .contextMenu {
            Button {
                onEdit?()
            } label: {
                Label("Edit", systemImage: "pencil")
            }
        }
    }
}

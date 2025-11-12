import SwiftUI

// This SwiftUI view provides a list of useful external study resources with quick access links for students.
struct RootTabView: View {
    @State private var selectedTab = 0
    var body: some View {
        ZStack(alignment: .bottom) {
            Group {
                switch selectedTab {
                case 0: NavigationStack { HomeView() }
                case 1: NavigationStack { SessionsView() }
                case 2: NavigationStack { SwipeBuddyView() }
                case 3: NavigationStack { ChatListView() }
                case 4: NavigationStack { ResourcesView() }
                default: NavigationStack { HomeView() }
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            
            ZStack(alignment: .bottom) {
                HStack(spacing: 0) {
                    tabButton(icon: "house", label: "Home", index: 0)
                        .scaleEffect(0.9)
                    tabButton(icon: "calendar", label: "Sessions", index: 1)
                        .scaleEffect(0.9)
                    Spacer()
                        .frame(width: 60)
                    tabButton(icon: "bubble.left.and.bubble.right", label: "Chat", index: 3)
                        .scaleEffect(0.9)
                    tabButton(icon: "books.vertical", label: "Resources", index: 4)
                        .scaleEffect(0.9)
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 12)
                .background(.ultraThinMaterial)
                .clipShape(Capsule())
                .shadow(radius: 10)
                .padding(.bottom, 8)

                Button(action: { selectedTab = 2 }) {
                    VStack(spacing: 4) {
                        Image(systemName: "magnifyingglass")
                            .font(.system(size: 20, weight: .bold))
                            .foregroundColor(.white)
                            .padding(20)
                            .background(Color.blue)
                            .clipShape(Circle())
                            .shadow(radius: 8)
                        Text("Find Buddy")
                            .font(.caption2)
                            .foregroundColor(selectedTab == 2 ? .blue : .gray)
                    }
                }
                .offset(y: -20)
            }
        }
    }
    
    func tabButton(icon: String, label: String, index: Int) -> some View {
        Button(action: { selectedTab = index }) {
            VStack(spacing: 4) {
                Image(systemName: icon)
                    .font(.system(size: selectedTab == index ? 22 : 20, weight: .semibold))
                    .foregroundColor(selectedTab == index ? .blue : .gray)
                Text(label)
                    .font(.caption2)
                    .foregroundColor(selectedTab == index ? .blue : .gray)
            }
            .frame(maxWidth: .infinity)
        }
    }
}

struct ChatListView: View {
    var body: some View {
        ChatsListView()
        .navigationTitle("Chat")
    }
}

struct ResourcesView: View {
    @Environment(\.openURL) private var openURL // Environment property to handle opening external URLs

    // Struct representing a single resource item with title, icon, and URL
    private struct ResourceItem: Identifiable {
        let id = UUID()
        let title: String
        let systemImage: String
        let url: URL
    }

    // Predefined list of learning resource links with icons and titles
    private let resources: [ResourceItem] = [
        .init(title: "Khan Academy — Calculus", systemImage: "book.closed", url: URL(string: "https://www.khanacademy.org/math/calculus-1")!),
        .init(title: "MIT OpenCourseWare — Linear Algebra", systemImage: "graduationcap", url: URL(string: "https://ocw.mit.edu/courses/18-06-linear-algebra-spring-2010/")!),
        .init(title: "Paul's Online Math Notes", systemImage: "doc.text", url: URL(string: "https://tutorial.math.lamar.edu/")!),
        .init(title: "Physics Classroom", systemImage: "atom", url: URL(string: "https://www.physicsclassroom.com/")!),
        .init(title: "BioInteractive (HHMI)", systemImage: "leaf", url: URL(string: "https://www.biointeractive.org/")!),
        .init(title: "Coursera — Study Skills", systemImage: "rectangle.on.rectangle.angled", url: URL(string: "https://www.coursera.org/search?query=study%20skills")!),
        .init(title: "Notion Templates for Students", systemImage: "square.and.pencil", url: URL(string: "https://www.notion.so/templates/students")!),
        .init(title: "Quizlet", systemImage: "square.grid.2x2", url: URL(string: "https://quizlet.com/latest")!)
    ]

    var body: some View {
        // Creates a list of resources, each opening an external link when tapped
        List(resources) { item in
            Button {
                openURL(item.url)
            } label: {
                HStack(spacing: 12) {
                    // Icon for the resource
                    Image(systemName: item.systemImage)
                        .foregroundStyle(.blue)
                    VStack(alignment: .leading, spacing: 2) {
                        // Title of the resource
                        Text(item.title)
                            .font(.body)
                        // Subtitle showing the URL host or full URL
                        Text(item.url.host() ?? item.url.absoluteString)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    // Navigation arrow indicating link
                    Image(systemName: "arrow.up.right")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                .padding(.vertical, 6)
            }
            .buttonStyle(.plain)
        }
        .listStyle(.insetGrouped)
        .navigationTitle("Resources")
    }
}

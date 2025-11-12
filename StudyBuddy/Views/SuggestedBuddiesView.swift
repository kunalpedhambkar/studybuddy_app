// This view displays suggested study buddies with search and subject filter options,
// allowing navigation to profile and chat screens.

import SwiftUI

// Defines navigation destinations for viewing a profile or starting a chat
private enum BuddyRoute: Hashable, Identifiable {
    case profile(StudentProfile)
    case chat(StudentProfile)

    var id: String {
        switch self {
        case .profile(let p): return "profile-\(p.id.uuidString)"
        case .chat(let p):    return "chat-\(p.id.uuidString)"
        }
    }
}

struct SuggestedBuddiesView: View {
    // All available student profiles to suggest from
    let allProfiles: [StudentProfile]
    // Optional initial subject to focus/filter on when view appears
    let initialFocusSubject: String?

    // Current search query entered by user
    @State private var query: String = ""
    // Currently selected subject chip filter
    @State private var selectedSubject: String? = nil
    // Filtered list of profiles based on query and subject
    @State private var results: [StudentProfile] = []
    // Current navigation route (profile or chat)
    @State private var route: BuddyRoute? = nil

    private let chips = ["Math", "Physics", "Chemistry"]
    private let hPadding: CGFloat = 16

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {

                // Title
                Text("Suggested Buddies")
                    .font(.title).bold()
                    .padding(.horizontal, hPadding)
                    .padding(.top, 8)

                // Search bar with magnifying glass icon
                HStack(spacing: 8) {
                    Image(systemName: "magnifyingglass").foregroundStyle(.secondary)
                    TextField("Search by subject or name", text: $query)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .onChange(of: query) { _, _ in applyFilters() }
                }
                .padding(12)
                .background(RoundedRectangle(cornerRadius: 16).fill(Color(.systemGray6)))
                .padding(.horizontal, hPadding)

                // Horizontal scrollable chips for subject filtering
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 10) {
                        ForEach(chips, id: \.self) { t in
                            Chip(title: t, isSelected: selectedSubject == t) {
                                selectedSubject = (selectedSubject == t) ? nil : t
                                applyFilters()
                            }
                        }
                    }
                    .padding(.horizontal, hPadding)
                    .padding(.vertical, 4)
                }
                
                // List of filtered buddy results
                LazyVStack(spacing: 16) {
                    ForEach(results) { p in
                        BuddyResultCard(
                            profile: p,
                            onViewProfile: { route = .profile($0) },
                            onStartChat:   { route = .chat($0) }
                        )
                        .padding(.horizontal, hPadding)
                    }
                }

                Spacer(minLength: 16)
            }
        }
        .scrollIndicators(.hidden)
        .background(Color(.systemGroupedBackground))
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            selectedSubject = initialFocusSubject
            results = allProfiles
            applyFilters()
        }
        .navigationDestination(item: $route) { route in
            switch route {
            case .profile(let profile):
                ProfileDetailView(profile: profile)
            case .chat(let profile):
                ChatThreadView(with: profile)
            }
        }
    }

    // Applies filters based on selected subject and search query
    private func applyFilters() {
        var r = allProfiles

        // Filter by subject chip if selected
        if let tag = selectedSubject {
            let needles: [String]
            switch tag {
            case "Math":      needles = ["math", "algebra", "calculus", "discrete"]
            case "Physics":   needles = ["physics", "mechanics", "electromagnetism", "quantum", "thermodynamics"]
            case "Chemistry": needles = ["chemistry", "organic", "inorganic", "physical"]
            default:          needles = []
            }
            r = r.filter { p in
                let hay = (p.subjects + [p.major]).joined(separator: " ").lowercased()
                return needles.contains { hay.contains($0) }
            }
        }

        // Filter by text query if not empty
        let q = query.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        if !q.isEmpty {
            r = r.filter { p in
                let hay = ([p.name] + p.subjects + [p.university, p.major]).joined(separator: " ").lowercased()
                return hay.contains(q)
            }
        }

        results = r
    }
}

// Card view displaying a buddy's info with profile and chat buttons
private struct BuddyResultCard: View {
    let profile: StudentProfile
    let onViewProfile: (StudentProfile) -> Void
    let onStartChat: (StudentProfile) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {

            // Top section with name, university, major, and buttons
            HStack(alignment: .top, spacing: 12) {
                VStack(alignment: .leading, spacing: 6) {
                    Text(profile.name)
                        .font(.headline)

                    Text("\(profile.university) · \(profile.major)")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)

                    // Buttons for viewing profile and starting chat
                    HStack(spacing: 12) {
                        OutlineButton(title: "View Profile") { onViewProfile(profile) }
                            .frame(maxWidth: .infinity)
                            .frame(height: 40)
                            .lineLimit(1)
                        PrimaryButton(title: "Start Chat") { onStartChat(profile) }
                            .frame(maxWidth: 95)
                            .frame(height: 40)
                            .lineLimit(1)
                    }
                    .padding(.top, 6)
                    .frame(maxWidth: .infinity)
                }
                .layoutPriority(1)
                .frame(maxWidth: .infinity, alignment: .leading)

                // Avatar icon on right side
                ZStack {
                    RoundedRectangle(cornerRadius: 16)
                        .fill(Color(.secondarySystemBackground))
                    Image(systemName: profile.avatarSystemImage)
                        .font(.system(size: 48))
                }
                .frame(width: 104, height: 104)
            }

            // Flow layout of subject tags
            TagFlowLayout(spacing: 10) {
                ForEach(profile.subjects, id: \.self) { s in
                    Text(s)
                        .font(.subheadline)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(Capsule().fill(Color(.systemGray6)))
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(Color(.systemBackground))
                .shadow(color: .black.opacity(0.05), radius: 6, x: 0, y: 2)
        )
    }
}

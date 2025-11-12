import SwiftUI

/// A SwiftUI view providing a searchable interface to find study buddies by subject or name,
/// featuring subject filter chips and live search results.
struct SearchView: View {
    @EnvironmentObject private var homeVM: HomeViewModel // Provides profile data for filtering and search

    private var allProfiles: [StudentProfile] { homeVM.allProfiles }

    @State private var query: String = "" // Current search query string
    @State private var results: [StudentProfile] = [] // Filtered search results
    private let hPadding: CGFloat = 16
    private let chips = ["Math", "Physics", "Chemistry"]
    @State private var selectedSubject: String? = nil // Currently selected subject filter

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {

                // Title
                Text("Search")
                    .font(.largeTitle).bold()
                    .padding(.horizontal, hPadding)
                    .padding(.top, 8)

                // Search bar with magnifying glass icon and text field
                HStack(spacing: 8) {
                    Image(systemName: "magnifyingglass").foregroundStyle(.secondary)
                    TextField("Find by subject or name", text: $query)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .onChange(of: query) { _, _ in applyFilters() } // Update results on query change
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
                                applyFilters() // Update results on chip selection change
                            }
                        }
                    }
                    .padding(.horizontal, hPadding)
                    .padding(.vertical, 4)
                }

                // Results list showing filtered profiles with navigation links
                LazyVStack(spacing: 16) {
                    ForEach(results) { p in
                        NavigationLink {
                            ProfileDetailView(profile: p)
                        } label: {
                            BuddySearchRow(profile: p)
                                .padding(.horizontal, hPadding)
                        }
                        .buttonStyle(.plain)
                    }
                }

                Spacer(minLength: 16)
            }
        }
        .background(Color(.systemGroupedBackground))
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            results = allProfiles
            applyFilters() // Initialize results on appear
        }
    }

    // Applies subject and query filters to allProfiles and updates results
    private func applyFilters() {
        var r = allProfiles

        // Filter by selected subject chip if any
        if let tag = selectedSubject {
            let needles: [String]
            switch tag {
            case "Math":      needles = ["math", "algebra", "calculus", "discrete"]
            case "Physics":   needles = ["physics", "mechanics", "electromagnetism", "quantum", "thermodynamics"]
            case "Chemistry": needles = ["chemistry", "organic", "inorganic", "physical"]
            default:          needles = []
            }
            // Keep profiles containing any of the subject keywords in their subjects or major
            r = r.filter { p in
                let hay = (p.subjects + [p.major]).joined(separator: " ").lowercased()
                return needles.contains { hay.contains($0) }
            }
        }

        // Filter by text query if not empty
        let q = query.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        if !q.isEmpty {
            // Keep profiles containing query in name, subjects, university, or major
            r = r.filter { p in
                let hay = ([p.name] + p.subjects + [p.university, p.major])
                    .joined(separator: " ")
                    .lowercased()
                return hay.contains(q)
            }
        }

        results = r
    }
}


/// A view representing a single row in the search results list,
/// showing profile avatar, name, university, major, and online status.
private struct BuddySearchRow: View {
    let profile: StudentProfile

    var body: some View {
        HStack(spacing: 12) {
            // Avatar with background circle and system image
            ZStack {
                Circle().fill(Color(.systemGray6))
                Image(systemName: profile.avatarSystemImage)
                    .font(.system(size: 22))
            }
            .frame(width: 44, height: 44)

            // Profile info: name and university · major
            VStack(alignment: .leading, spacing: 4) {
                Text(profile.name)
                    .font(.headline)
                Text("\(profile.university) · \(profile.major)")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
            }
            Spacer()
            // Online status indicator
            if profile.isOnline {
                Circle().fill(Color.green).frame(width: 10, height: 10)
            }
        }
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 14)
                .fill(Color(.systemBackground))
                .shadow(color: .black.opacity(0.05), radius: 4, x: 0, y: 1)
        )
    }
}

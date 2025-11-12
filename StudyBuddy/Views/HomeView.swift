// This SwiftUI view serves as the home screen for StudyBuddy, showing greetings, search, sessions, buddies, and study tips.
//
import SwiftUI
import FirebaseAuth
import FirebaseFirestore

struct HomeView: View {
    @StateObject private var vm = HomeViewModel()
    @EnvironmentObject private var auth: AuthViewModel
    @Environment(\.openURL) private var openURL

    // UI state
    @State private var showEditProfile = false
    @State private var seeAll = false
    @State private var selectedProfile: StudentProfile?
    @State private var preselectSubject: String? = nil
    @State private var hideIncompleteBanner = false

    // Grid layout for buddies
    private let gridCols: [GridItem] = [
        GridItem(.flexible(), spacing: 16),
        GridItem(.flexible(), spacing: 16)
    ]

    // You can customize this with the actual user’s first name if you have it
    private var userName: String {
        auth.user?.displayName?.components(separatedBy: " ").first ?? "there"
    }

    // A small subset to preview (avoid super-long home screens)
    private var previewBuddies: [StudentProfile] {
        // Exclude the signed-in user from suggestions
        let currentName = auth.user?.displayName?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""

        // Base list from subject-overlap suggestions
        var result = vm.suggestedProfiles.filter { $0.name.trimmingCharacters(in: .whitespacesAndNewlines) != currentName }

        // If suggestions are empty, fall back to allProfiles (still excluding self)
        if result.isEmpty {
            result = vm.allProfiles.filter { $0.name.trimmingCharacters(in: .whitespacesAndNewlines) != currentName }
        }

        // Top up to at least 8 using the broader pool (excluding current user and duplicates)
        if result.count < 8 {
            let existingIDs = Set(result.map { $0.id })
            let fallbackPool = vm.allProfiles.filter { profile in
                let trimmed = profile.name.trimmingCharacters(in: .whitespacesAndNewlines)
                let notMe = trimmed != currentName
                let notDuplicate = !existingIDs.contains(profile.id)
                return notMe && notDuplicate
            }
            let needed = max(0, 8 - result.count)
            result.append(contentsOf: fallbackPool.prefix(needed))
        }

        // If profile is incomplete, cap to 8. Otherwise return full list (which will be >= 8 if available)
        return vm.isProfileComplete ? result : Array(result.prefix(8))
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    // GreetingHeader displays a personalized greeting to the user at the top of the Home screen
                    GreetingHeader(userName: userName) // UI component showing a personalized greeting based on userName

                    // Incomplete profile banner — minimal, aesthetic, dismissible
                    // Search entry
                    NavigationLink {
                        SearchView()
                            .environmentObject(vm)   // ensures SearchView has access to HomeViewModel
                    } label: {
                        HStack(spacing: 10) {
                            Image(systemName: "magnifyingglass")
                                .foregroundStyle(.secondary)
                            Text("Find by subject")
                                .foregroundStyle(.secondary)
                            Spacer()
                        }
                        .padding(12)
                        .frame(maxWidth: .infinity)
                        .background(RoundedRectangle(cornerRadius: 16).fill(Color(.systemGray6)))
                        .padding(.horizontal, 16)
                    }
                    .buttonStyle(.plain)

                    if !vm.isProfileComplete && !hideIncompleteBanner {
                        let missingList = vm.missingFields
                            .filter { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }

                        HStack(alignment: .center, spacing: 12) {
                            Image(systemName: "exclamationmark.triangle.fill")
                                .imageScale(.large)
                                .foregroundStyle(.orange)
                                .frame(width: 28, height: 28)

                            VStack(alignment: .leading, spacing: 4) {
                                Text("Complete your profile")
                                    .font(.headline)
                                Text("Help us match you better.")
                                    .font(.subheadline)
                                    .foregroundStyle(.secondary)

                                if !missingList.isEmpty {
                                    Text("Missing: " + missingList.joined(separator: ", "))
                                        .font(.footnote)
                                        .foregroundStyle(.secondary)
                                }

                                HStack(spacing: 10) {
                                    Button("Complete now") { showEditProfile = true }
                                        .buttonStyle(.borderedProminent)
                                        .controlSize(.small)

                                    Button("Dismiss") { hideIncompleteBanner = true }
                                        .buttonStyle(.bordered)
                                        .controlSize(.small)
                                }
                                .padding(.top, 4)
                            }

                            Spacer(minLength: 0)

                            Button {
                                hideIncompleteBanner = true
                            } label: {
                                Image(systemName: "xmark.circle.fill")
                                    .imageScale(.medium)
                                    .foregroundStyle(.secondary)
                            }
                            .accessibilityLabel("Dismiss incomplete profile notice")
                        }
                        .padding(12)
                        .frame(maxWidth: .infinity)
                        .background(
                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .fill(Color(.systemGray6))
                        )
                        .padding(.horizontal, 16)
                        .transition(.move(edge: .top).combined(with: .opacity))
                        .animation(.easeInOut(duration: 0.25), value: vm.isProfileComplete)
                    }
                    
                    // Scheduled Sessions — appears before Suggested Buddies
                    if !vm.scheduledSessions.isEmpty {
                        HStack {
                            Text("Scheduled Sessions")
                                .font(.headline)
                            Spacer()
                        }
                        .padding(.horizontal, 8)

                        TabView {
                            ForEach(vm.scheduledSessions) { s in
                                HStack(alignment: .center, spacing: 16) {
                                    VStack(alignment: .leading, spacing: 16) {
                                        HStack(spacing: 16) {
                                            Image(systemName: s.illustrationSystemImage)
                                                .foregroundStyle(.secondary)
                                            Text(s.title)
                                                .font(.headline)
                                                .lineLimit(1)
                                        }
                                        Text("\(s.time) • \(s.location)")
                                            .font(.subheadline)
                                            .foregroundStyle(.secondary)
                                        Button("Join") {
                                            if let url = s.joinURL { openURL(url) }
                                        }
                                        .buttonStyle(.borderedProminent)
                                        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                                        .controlSize(.regular)
                                    }
                                    Spacer()
                                    Image(systemName: s.illustrationSystemImage)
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
                            }
                        }
                        .frame(height: 200)
                        .tabViewStyle(.page)
                        .indexViewStyle(.page(backgroundDisplayMode: .always))
                        .padding(.bottom, 8)
                    }


                    // Suggested buddies section
                    HStack {
                        Text("Suggested Buddies")
                            .font(.headline)
                        Spacer()
                        Button("See all") {
                            preselectSubject = nil
                            seeAll = true
                        }
                        .font(.subheadline)
                    }
                    .padding(.horizontal, 8)

                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 2) {
                            ForEach(previewBuddies) { p in
                                Button {
                                    selectedProfile = p
                                } label: {
                                    BuddyGridItem(profile: p)
                                        .frame(width: 150) // fixed card width for clean horizontal layout
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(.horizontal, 0)
                        .padding(.vertical, 4)
                    }

                    // Tips
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Study Tips")
                            .font(.headline)
                            .padding(.horizontal, 16)

                        VStack(spacing: 14) {
                            ForEach(vm.tips) { tip in
                                Button {
                                    // Build a reasonable search URL from the tip content
                                    let queryBase = tip.subtitle.isEmpty ? tip.title : "\(tip.title) \(tip.subtitle)"
                                    let encoded = queryBase.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? tip.title
                                    if let url = URL(string: "https://www.google.com/search?q=\(encoded)") {
                                        openURL(url)
                                    }
                                } label: {
                                    TipsCard(tip: tip)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(.horizontal, 16)
                    }

                    Spacer(minLength: 32)
                }
                .padding(.top, 12)
            }
            .background(AppColor.bg)
            // Load data + start profile listener
            .task {
                await vm.load()
                Task { vm.startSessionsListener() }
                vm.startProfileListener()
            }
            // See-all destination with required initializer
            .navigationDestination(isPresented: $seeAll) {
                SuggestedBuddiesView(
                    allProfiles: vm.suggestedProfiles,
                    initialFocusSubject: preselectSubject
                )
                .environmentObject(vm)
            }
            // Profile detail when tapping a card
            .navigationDestination(item: $selectedProfile) { profile in
                ProfileDetailView(profile: profile)
            }
            .toolbar(.hidden, for: .navigationBar)
            // Sheet to edit profile
            .sheet(isPresented: $showEditProfile) {
                EditProfileView()
            }
        }
        .onAppear {
            hideIncompleteBanner = false
        }
    }
}

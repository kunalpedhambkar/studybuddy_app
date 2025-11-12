//  This SwiftUI view displays a stack of buddy cards that users can swipe left or right to like or skip,
//  similar to a Tinder-style user interface.
//

import SwiftUI
import FirebaseFirestore
import UIKit

struct SwipeBuddyView: View {
    @EnvironmentObject private var auth: AuthViewModel // manages user authentication and current user info
    @State private var profiles: [StudentProfile] = [] // loaded buddy profiles to display
    @State private var topIndex: Int = 0 // index of the current top card being shown
    @State private var isLoading = true
    @State private var showSwipeHint = false

    var body: some View {
        ZStack {
            if isLoading {
                ProgressView("Loading Buddies...") // show loading indicator while fetching profiles
            } else if profiles.isEmpty {
                Text("No more buddies available")
                    .font(.headline)
                    .foregroundColor(.gray) // message when no profiles remain
            } else {
                // display buddy cards stacked with offset and zIndex
                ForEach(Array(profiles.enumerated()), id: \.element.id) { index, profile in
                    if index >= topIndex {
                        BuddyCard(profile: profile)
                            .offset(y: min(Double(index - topIndex) * 6, 18)) // slight vertical offset for stacked effect
                            .zIndex(Double(profiles.count - index)) // ensure top cards appear above lower ones
                            .gesture(
                                DragGesture()
                                    .onEnded { value in
                                        handleSwipe(value.translation.width, profile) // handle swipe left/right
                                    }
                            )
                            .animation(.spring(), value: topIndex)
                    }
                }
            }
            // Overlay for swipe hint instructions
            if showSwipeHint {
                SwipeHintOverlay {
                    UserDefaults.standard.set(true, forKey: "hasSeenSwipeHint") // mark hint as seen
                    withAnimation(.easeOut) { showSwipeHint = false } // dismiss overlay with animation
                }
                .transition(.opacity)
            }
        }
        .padding()
        .background(Color(.systemBackground))
        .navigationTitle("Find a Buddy")
        .navigationBarTitleDisplayMode(.inline)
        .safeAreaInset(edge: .bottom) {
            Color.clear
                .frame(height: 150) // matches tab bar + floating button height to avoid overlap
                .allowsHitTesting(false)
        }
        .task { await loadProfiles() } // load profiles asynchronously on appear
        .onAppear {
            if !UserDefaults.standard.bool(forKey: "hasSeenSwipeHint") {
                showSwipeHint = true // show swipe hint if not seen before
            }
        }
    }

    // MARK: - Logic

    private func loadProfiles() async {
        guard let user = auth.user else {
            isLoading = false
            return
        }

        let db = Firestore.firestore()
        do {
            // 1) Read my profile to get university
            let meDoc = try await db.collection("profiles").document(user.uid).getDocument()
            let uni = (meDoc.data()? ["university"] as? String ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
            guard !uni.isEmpty else {
                await MainActor.run { self.isLoading = false }
                return
            }

            // 2) Fetch only same-university profiles (exclude me)
            let snapshot = try await db.collection("profiles")
                .whereField("university", isEqualTo: uni)
                .getDocuments()

            // 3) Filter out invalid or incomplete profiles, exclude current user
            let others: [StudentProfile] = snapshot.documents.compactMap { d in
                guard d.documentID != user.uid else { return nil }
                let x = d.data()
                let name = (x["name"] as? String) ?? (x["displayName"] as? String) ?? ""
                guard !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return nil }
                return StudentProfile(
                    name: name,
                    subjects: (x["subjects"] as? [String]) ?? [],
                    university: uni,
                    major: (x["major"] as? String) ?? "",
                    avatarSystemImage: "person.crop.circle", // view expects a system image name
                    isOnline: (x["isOnline"] as? Bool) ?? true,
                    matchScore: x["matchScore"] as? Int,
                    availability: (x["availability"] as? [String]) ?? [],
                    studyStyle: x["studyStyle"] as? String
                )
            }

            await MainActor.run {
                self.profiles = others.shuffled() // randomize order
                self.isLoading = false
            }
        } catch {
            print("🔥 SwipeBuddy load error:", error.localizedDescription)
            await MainActor.run { self.isLoading = false }
        }
    }

    // Handles swipe gestures: right = like, left = skip
    // Placeholder for saving likes to Firestore if needed
    private func handleSwipe(_ width: CGFloat, _ profile: StudentProfile) {
        if abs(width) < 100 { return } // ignore weak swipes
        if width > 0 {
            print("✅ Liked \(profile.name)")
            // TODO: save like in Firestore if needed
        } else {
            print("❌ Skipped \(profile.name)")
        }
        topIndex += 1 // move to next card
    }
}

// MARK: - SwipeHintOverlay

private struct SwipeHintOverlay: View {
    var dismiss: () -> Void
    @State private var phase: Bool = false

    var body: some View {
        ZStack {
            Color.black.opacity(0.45) // dimmed background
                .ignoresSafeArea()
            VStack(spacing: 14) {
                Text("Swipe cards")
                    .font(.title3).bold()
                    .foregroundColor(.primary)
                Text("Swipe right to like • left to pass")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                HStack(spacing: 40) {
                    // Left arrow with pulsing animation
                    Image(systemName: "arrow.left.circle.fill")
                        .font(.system(size: 34, weight: .semibold))
                        .symbolRenderingMode(.hierarchical)
                        .foregroundColor(.blue)
                        .offset(x: phase ? -8 : 0)
                        .opacity(phase ? 0.6 : 1)
                        .animation(.easeInOut(duration: 0.8).repeatForever(autoreverses: true), value: phase)
                    // Hand icon with vertical bobbing animation
                    Image(systemName: "hand.draw.fill")
                        .font(.system(size: 28, weight: .regular))
                        .foregroundColor(.secondary)
                        .offset(y: phase ? -4 : 4)
                        .animation(.easeInOut(duration: 0.8).repeatForever(autoreverses: true), value: phase)
                    // Right arrow with pulsing animation
                    Image(systemName: "arrow.right.circle.fill")
                        .font(.system(size: 34, weight: .semibold))
                        .symbolRenderingMode(.hierarchical)
                        .foregroundColor(.green)
                        .offset(x: phase ? 8 : 0)
                        .opacity(phase ? 0.6 : 1)
                        .animation(.easeInOut(duration: 0.8).repeatForever(autoreverses: true), value: phase)
                }
                // "Got it" button dismisses the overlay when tapped
                Button("Got it") {
                    dismiss()
                }
                .padding(.horizontal, 18)
                .padding(.vertical, 10)
                .background(.ultraThinMaterial)
                .clipShape(Capsule())
            }
            .padding(20)
            .background(.thinMaterial)
            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
            .padding(32)
        }
        .onAppear {
            phase = true // start animations
            // Auto-hide after 5 seconds
            DispatchQueue.main.asyncAfter(deadline: .now() + 5) {
                withAnimation(.easeOut(duration: 0.6)) {
                    dismiss()
                }
            }
        }
    }
}

// MARK: - BuddyCard

private struct BuddyCard: View {
    let profile: StudentProfile
    @State private var offset: CGSize = .zero
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        VStack(spacing: 16) {
            // Display avatar image, loading from URL if available
            if let url = URL(string: profile.avatarSystemImage), profile.avatarSystemImage.hasPrefix("http") {
                AsyncImage(url: url) { phase in
                    switch phase {
                    case .empty:
                        ProgressView()
                    case .success(let image):
                        image.resizable().scaledToFill()
                    case .failure:
                        Image(systemName: "person.circle.fill")
                            .resizable()
                            .scaledToFit()
                            .foregroundColor(.gray)
                    @unknown default:
                        EmptyView()
                    }
                }
                .background(.thinMaterial)
                .frame(height: 440)
                .clipShape(RoundedRectangle(cornerRadius: 24))
            } else {
                // fallback system image avatar
                Image(systemName: "person.circle.fill")
                    .resizable()
                    .scaledToFit()
                    .frame(height: 440)
                    .foregroundColor(.gray)
                    .background(.thinMaterial)
                    .clipShape(RoundedRectangle(cornerRadius: 24))
            }

            VStack(alignment: .leading, spacing: 8) {
                Text(profile.name)
                    .font(.title.bold())
                Text(profile.university)
                    .font(.headline)
                    .foregroundColor(.secondary)
                HStack(spacing: 8) {
                    // show up to 3 subjects as tags
                    ForEach(profile.subjects.prefix(3), id: \.self) {
                        Text($0)
                            .padding(.vertical, 6)
                            .padding(.horizontal, 12)
                            .background(Color(.tertiarySystemFill))
                            .cornerRadius(8)
                            .foregroundStyle(Color.primary)
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 14)
        }
        .padding()
        .frame(maxWidth: .infinity)
        .background(Color(.secondarySystemBackground))
        .cornerRadius(28)
        .overlay(
            RoundedRectangle(cornerRadius: 28)
                .stroke(Color(.quaternaryLabel), lineWidth: 0.5)
        )
        // subtle shadow, none in dark mode
        .shadow(color: scheme == .dark ? .clear : .black.opacity(0.12), radius: 12, x: 0, y: 6)
        // offset and rotation based on drag gesture
        .offset(x: offset.width, y: offset.height * 0.1)
        .rotationEffect(.degrees(Double(offset.width / 10)))
        // scale down slightly when dragged horizontally
        .scaleEffect(1 - min(abs(offset.width), 300) / 1800)
        .gesture(
            DragGesture()
                .onChanged { gesture in
                    withAnimation(.interactiveSpring()) {
                        offset = gesture.translation // update drag offset
                    }
                }
                .onEnded { gesture in
                    withAnimation(.spring()) {
                        if abs(gesture.translation.width) > 120 {
                            // fling card off screen
                            offset.width = gesture.translation.width > 0 ? 1000 : -1000
                        } else {
                            offset = .zero // snap back if not far enough
                        }
                    }
                }
        )
        .animation(.spring(), value: offset)
    }
}

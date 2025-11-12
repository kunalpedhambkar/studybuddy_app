// This file defines reusable SwiftUI UI components such as buttons, cards, grids, and chips for the StudyBuddy app interface.
import SwiftUI


struct GreetingHeader: View {
    @State private var showProfile = false
    var userName: String = "User"
    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 6) {
                Text("StudyBuddy").font(.custom("Arial Rounded MT Bold", size: 20)).bold().padding(.vertical, 8)
                HStack(spacing: 6){
                    Text("Hi, \(userName)").font(.title3).bold()
                    Text("👋 Ready to study?").font(.title3)
                }
            }
            Spacer()
            Button {
                showProfile = true
            } label: {
                Image(systemName: "person.crop.circle.badge")
                    .font(.system(size: 28, weight: .semibold))
            }
            .sheet(isPresented: $showProfile) {
                ProfileView()
                    .presentationDetents([.medium, .large])
            }
        }
        .padding(.horizontal, 16)
    }
}


import SwiftUI

struct TodaySessionCard: View {
    let session: StudySession

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 6) {
                Text("Today’s Session")
                    .font(.caption)
                    .foregroundColor(.secondary)
                Text(session.title)
                    .font(.headline)
                Text("\(session.time) • \(session.location)")
                    .font(.subheadline)
                    .foregroundColor(.secondary)

                Button("Join") {
                    if let url = session.joinURL {
                        UIApplication.shared.open(url)
                    }
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
            }

            Spacer()
            Image(systemName: session.illustrationSystemImage)
                .resizable()
                .scaledToFit()
                .frame(width: 60, height: 60)
                .padding(8)
                .background(Color(.systemGray6))
                .clipShape(RoundedRectangle(cornerRadius: 12))
        }
        .padding()
        .background(RoundedRectangle(cornerRadius: 16).fill(Color(.systemGray6)))
    }
}


struct PrimaryButton: View {
    let title: String; let action: () -> Void
    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.headline)
                .padding(.vertical, 10)
                .frame(maxWidth: .infinity)
                .background(AppColor.accent)
                .foregroundStyle(.white)
                .clipShape(RoundedRectangle(cornerRadius: 12))
        }
    }
}

struct OutlineButton: View {
    let title: String; let action: () -> Void
    var body: some View {
        Button(action: action) {
            HStack(spacing: 6) {
                Text(title).font(.headline)
                Image(systemName: "chevron.right").font(.subheadline)
            }
            .padding(.vertical, 10)
            .frame(maxWidth: .infinity)
            .background(RoundedRectangle(cornerRadius: 12)
                .stroke(Color.gray.opacity(0.25), lineWidth: 1))
        }
    }
}

// Chip is a small, capsule-shaped button used as a tag or filter option.
struct Chip: View {
    // The text displayed inside the chip.
    let title: String
    // Whether the chip is selected; changes the background color to indicate selection.
    let isSelected: Bool
    // Action to perform when the chip is tapped.
    let action: () -> Void
    var body: some View {
        // Displays a capsule-shaped button used as a tag or filter option.
        Button(action: action) {
            Text(title)
                .font(.subheadline)
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
                // isSelected changes the background color to indicate selection.
                .background(Capsule().fill(isSelected ? Color(.systemGray5) : Color(.systemGray6)))
        }
        .buttonStyle(.plain)
    }
}


struct SearchBoxButton: View {
    var onTap: () -> Void
    var body: some View {
        Button(action: onTap) {
            HStack(spacing: 10) {
                Image(systemName: "magnifyingglass").foregroundStyle(.secondary)
                Text("Find by subject").foregroundStyle(.secondary)
                Spacer()
            }
            .padding()
            .background(RoundedRectangle(cornerRadius: 16).fill(Color(.systemGray6)))
        }
        .padding(.horizontal, 16)
        .buttonStyle(.plain)
        .accessibilityLabel("Find by subject")
    }
}


struct BuddyGridItem: View {
    let profile: StudentProfile
    var body: some View {
        VStack(spacing: 8) {
            ZStack {
                Circle().fill(Color(.systemGray6))
                    .frame(width: 88, height: 88)
                Image(systemName: profile.avatarSystemImage)
                    .font(.system(size: 42))
            }
            Text(profile.name.components(separatedBy: " ").first ?? profile.name)
                .font(.subheadline).bold()
                .lineLimit(1).minimumScaleFactor(0.85)
                .frame(maxWidth: .infinity)

            Text(profile.isOnline ? "Online" : "Offline")
                .font(.caption)
                .foregroundStyle(profile.isOnline ? .green : .secondary)
        }
        .frame(maxWidth: .infinity, alignment: .center)
    }
}


struct TipsCard: View {
    let tip: StudyTip
    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text(tip.title).font(.headline)
                Text(tip.subtitle).font(.subheadline).foregroundStyle(AppColor.textSecondary)
            }
            Spacer()
            ZStack {
                RoundedRectangle(cornerRadius: 16).fill(AppColor.card)
                    .frame(width: 96, height: 96)
                Image(systemName: tip.systemImage)
                    .font(.system(size: 32)).foregroundStyle(AppColor.accent)
            }
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 20)
                .strokeBorder(Color.gray.opacity(0.15))
                .background(RoundedRectangle(cornerRadius: 20).fill(AppColor.bg))
        )
    }
}

struct IncompleteProfileBanner: View {
    let missing: [String]
    var onEdit: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Profile not complete.")
                .font(.headline)
            Text("Please fill in more details to help us find the right StudyBuddy for you.")
                .font(.subheadline)
                .foregroundStyle(.secondary)

            if !missing.isEmpty {
                Text("Missing: " + missing.joined(separator: ", "))
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }

            Button("Complete profile") { onEdit() }
                .buttonStyle(.borderedProminent)
        }
        .padding(16)
        .background(RoundedRectangle(cornerRadius: 16).fill(Color(.secondarySystemBackground)))
    }
}

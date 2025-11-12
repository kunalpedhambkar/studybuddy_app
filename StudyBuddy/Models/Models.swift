//  Purpose:
//  - Defines lightweight view models and data containers for the UI.
//  - Includes chat/session/tip models and a richer `StudentProfile` used across views.
//
import SwiftUI

// MARK: - StudySession
// Immutable view model for a scheduled/ongoing study session card.

struct StudySession: Identifiable {
    // Stable card identity for SwiftUI lists/grids.
    let id = UUID()
    // Short headline for the session (e.g., "DSA Prep" ).
    let title: String
    // Human-readable time string (e.g., "Today 4–5 PM").
    let time: String
    // Meeting place or virtual room description.
    let location: String
    // Optional deep link to join the session.
    let joinURL: URL?
    // SF Symbol used for the session illustration.
    let illustrationSystemImage: String
}

// MARK: - StudyTip
// Simple tip model for onboarding or home feed cards.
struct StudyTip: Identifiable {
    // Stable identity for tip items.
    let id = UUID()
    // Title/headline for the tip.
    let title: String
    // Short supporting text.
    let subtitle: String
    // SF Symbol used as the tip icon.
    let systemImage: String
}

// MARK: - ChatMessage
// Minimal message model for chat transcript rendering.
struct ChatMessage: Identifiable {
    // Unique id for message diffing and animations.
    let id = UUID()
    // Sender user identifier (matches your auth/profile model).
    let senderId: String
    // Message body text.
    let text: String
    // Timestamp when the message was sent.
    let sentAt: Date
}

// MARK: - StudentProfile
// Rich profile model used for discovery/matching and UI rendering.
struct StudentProfile: Identifiable, Hashable, Codable {
    // Stable profile identifier; persisted and shared across views.
    let id: UUID
    // Display name for UI.
    let name: String
    // Subjects the student studies or is interested in.
    let subjects: [String]
    // University/Institution.
    let university: String
    // Major/primary discipline.
    let major: String
    // Default SF Symbol used when no avatar image is available.
    let avatarSystemImage: String
    // Presence indicator for quick status rendering.
    let isOnline: Bool
    // Optional computed/assigned match score for ranking.
    var matchScore: Int?
    // Weekly availability windows as simple strings (e.g., "Mon 4–6 PM").
    var availability: [String]
    // Preferred study style tag (e.g., "visual", "peer-led").
    var studyStyle: String?
    // Optional avatar configuration (custom seed/style/URL).
    var avatarSeed: String?
    var avatarStyle: String? // e.g., "initials", "identicon", "bottts", etc.
    var avatarURL: String?

    // MARK: - Initializer
    // Creates a profile with sensible defaults for optional presentation details.
    // - Parameters:
    //   - id: Stable UUID (defaults to a new UUID).
    //   - name: Display name.
    //   - subjects: Subject tags list.
    //   - university: Institution name.
    //   - major: Primary discipline.
    //   - avatarSystemImage: Fallback SF Symbol name.
    //   - isOnline: Presence flag.
    //   - matchScore: Optional ranking score.
    //   - availability: Free/busy descriptors.
    //   - studyStyle: Optional style tag.
    //   - avatarSeed/style/URL: Optional avatar configuration for renderers.
    init(id: UUID = UUID(),
         name: String,
         subjects: [String],
         university: String,
         major: String,
         avatarSystemImage: String,
         isOnline: Bool,
         matchScore: Int? = nil,
         availability: [String] = [],
         studyStyle: String? = nil,
         avatarSeed: String? = nil,
         avatarStyle: String? = nil,
         avatarURL: String? = nil) {
        self.id = id
        self.name = name
        self.subjects = subjects
        self.university = university
        self.major = major
        self.avatarSystemImage = avatarSystemImage
        self.isOnline = isOnline
        self.matchScore = matchScore
        self.availability = availability
        self.studyStyle = studyStyle
        self.avatarSeed = avatarSeed
        self.avatarStyle = avatarStyle
        self.avatarURL = avatarURL
    }
}

extension StudentProfile {
    // Initials used for placeholders when no image is present.
    var initials: String {
        let parts = name.split(separator: " ").prefix(2)
        return parts.map { String($0.prefix(1)).uppercased() }.joined()
    }

    // Best-effort avatar URL.
    // Prefers stored `avatarURL`; otherwise builds a DiceBear URL from seed & style.
    // Note: This is a UI helper and should not be used as a unique identity source.
    var resolvedAvatarURL: URL? {
        if let s = avatarURL, let url = URL(string: s) { return url }
        let seedBase = (avatarSeed?.trimmingCharacters(in: .whitespacesAndNewlines)).flatMap { $0.isEmpty ? nil : $0 }
        ?? name.trimmingCharacters(in: .whitespacesAndNewlines)
        let style = (avatarStyle?.isEmpty == false ? avatarStyle! : "initials")
        let safeSeed = seedBase.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? id.uuidString
        // Construct DiceBear API URL with style/seed and friendly visual defaults.
        let urlString = "https://api.dicebear.com/9.x/\(style)/png?seed=\(safeSeed)&radius=50&backgroundType=gradientLinear&fontWeight=700"
        return URL(string: urlString)
    }
}

// MARK: - AppColor
// Centralized semantic colors for quick theming in SwiftUI.
enum AppColor {
    // Background color following system light/dark.
    static let bg = Color(.systemBackground)
    // Card container background.
    static let card = Color(.secondarySystemBackground)
    // Secondary text color for captions/hints.
    static let textSecondary = Color.secondary
    // Accent color used across tappable elements.
    static let accent = Color.blue
}

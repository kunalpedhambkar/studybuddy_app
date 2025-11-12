// ViewModel managing home screen data including study tips, student profiles, profile completeness, and scheduled study sessions.

import SwiftUI
import FirebaseAuth
import FirebaseFirestore

@MainActor
final class HomeViewModel: ObservableObject {
    @Published var tips: [StudyTip] = [] // Study tips to display
    @Published var allProfiles: [StudentProfile] = [] // All student profiles from Firestore
    @Published var suggestedProfiles: [StudentProfile] = [] // Filtered profiles suggested to the user
    @Published var mySubjects: [String] = [] // Current user's subjects
    @Published var isProfileComplete: Bool = true // Flag for profile completeness
    @Published var missingFields: [String] = [] // Missing profile fields for completeness
    @Published var scheduledSessions: [StudySession] = [] // Scheduled study sessions to display
    @Published var scheduledSessionDocIds: [String] = [] // Document IDs of scheduled sessions (not currently used)

    private var sessionsListenerOwned: ListenerRegistration? // Firestore listener for sessions owned by user
    private var sessionsListenerMember: ListenerRegistration? // Firestore listener for sessions user is a member of

    private var profileListener: ListenerRegistration? // Firestore listener for current user's profile
    private var db = Firestore.firestore()

    func load() async {
        // Load tips & profiles
        do {
            // Load Study Tips
            let snapshot = try await db.collection("tips").getDocuments()
            let tips = snapshot.documents.compactMap { doc -> StudyTip? in
                let data = doc.data()
                guard let title = data["title"] as? String,
                      let subtitle = data["subtitle"] as? String,
                      let systemImage = data["systemImage"] as? String else { return nil }
                return StudyTip(title: title, subtitle: subtitle, systemImage: systemImage)
            }
            self.tips = tips

            // Load Profiles
            let profilesSnap = try await db.collection("profiles").getDocuments()
            let profiles = profilesSnap.documents.compactMap { doc -> StudentProfile? in
                let data = doc.data()

                // Accept either `displayName` or `name`
                let rawName = (data["displayName"] as? String) ?? (data["name"] as? String)
                let name = rawName?.trimmingCharacters(in: .whitespacesAndNewlines)
                guard let safeName = name, !safeName.isEmpty else { return nil }

                let subjects = (data["subjects"] as? [String]) ?? []
                let university = (data["university"] as? String) ?? ""
                let major = (data["major"] as? String) ?? ""
                let isOnline = (data["isOnline"] as? Bool) ?? true

                return StudentProfile(
                    name: safeName,
                    subjects: subjects,
                    university: university,
                    major: major,
                    avatarSystemImage: "person.circle",
                    isOnline: isOnline
                )
            }
            self.allProfiles = profiles
            self.recomputeSuggestions()
        } catch {
            print("Firestore load error: \(error.localizedDescription)")
        }

        // Load scheduled sessions (separate do–catch)
        do {
            let sesSnap = try await db.collection("sessions").getDocuments()
            let df = DateFormatter()
            df.dateFormat = "h:mma" // e.g., 3:00PM

            let sessions: [StudySession] = sesSnap.documents.compactMap { doc in
                let data = doc.data()
                let title = (data["title"] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines)
                let location = (data["location"] as? String) ?? "Online"

                // Accept either Timestamp or String for time
                var timeText = ""
                if let ts = data["time"] as? Timestamp {
                    timeText = df.string(from: ts.dateValue())
                } else if let t = data["time"] as? String {
                    timeText = t
                }

                let joinURL: URL? = (data["joinURL"] as? String).flatMap(URL.init(string:))
                guard let safeTitle = title, !safeTitle.isEmpty else { return nil }

                return StudySession(
                    title: safeTitle,
                    time: timeText,
                    location: location,
                    joinURL: joinURL,
                    illustrationSystemImage: "person.2"
                )
            }

            self.scheduledSessions = sessions
        } catch {
            print("Sessions load error: \(error.localizedDescription)")
        }
    }

    func startProfileListener() {
        guard let uid = Auth.auth().currentUser?.uid else { return }
        profileListener?.remove()
        profileListener = db.collection("profiles").document(uid)
            .addSnapshotListener { [weak self] snap, _ in
                guard let data = snap?.data() else { return }
                // Subjects for matching
                let subjects = data["subjects"] as? [String] ?? []
                // Completeness fields
                let university = (data["university"] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines)
                let major = (data["major"] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines)

                var missing: [String] = []
                if (university ?? "").isEmpty { missing.append("University") }
                if (major ?? "").isEmpty { missing.append("Major") }
                if subjects.isEmpty { missing.append("Subjects") }

                self?.mySubjects = subjects
                self?.missingFields = missing
                self?.isProfileComplete = missing.isEmpty
                self?.recomputeSuggestions()
            }
    }

    private func recomputeSuggestions() {
        let currentName = Auth.auth().currentUser?.displayName?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""

        // Exclude the current user from the pool
        let pool = allProfiles.filter { $0.name.trimmingCharacters(in: .whitespacesAndNewlines) != currentName }

        // If user has no subjects, use the full pool; otherwise, filter by overlap
        let mySet = Set(mySubjects.map { $0.lowercased() })
        var result: [StudentProfile]
        if mySet.isEmpty {
            result = pool
        } else {
            result = pool.filter { profile in
                let pSet = Set(profile.subjects.map { $0.lowercased() })
                return !mySet.isDisjoint(with: pSet)
            }
            // If too few matches, top up from the pool to ensure a reasonable list
            if result.count < 8 {
                let existingIDs = Set(result.map { $0.id })
                let needed = max(0, 8 - result.count)
                let topUp = pool.filter { !existingIDs.contains($0.id) }.prefix(needed)
                result.append(contentsOf: topUp)
            }
        }

        // If profile is incomplete, cap to 8; otherwise show full result
        suggestedProfiles = isProfileComplete ? result : Array(result.prefix(8))
    }

    // MARK: - Sessions realtime listeners
    func startSessionsListener() {
        // Prevent duplicate listeners
        guard sessionsListenerOwned == nil && sessionsListenerMember == nil else { return }
        guard let uid = Auth.auth().currentUser?.uid else {
            self.scheduledSessions = []
            return
        }

        let db = self.db

        // Listener A: sessions I own
        sessionsListenerOwned = db.collection("sessions")
            .whereField("ownerUid", isEqualTo: uid)
            .order(by: "updatedAt", descending: true)
            .addSnapshotListener { [weak self] _, _ in
                self?.refreshSessions(uid: uid)
            }

        // Listener B: sessions where I'm a member/participant
        sessionsListenerMember = db.collection("sessions")
            .whereField("memberUids", arrayContains: uid)
            .order(by: "updatedAt", descending: true)
            .addSnapshotListener { [weak self] _, _ in
                self?.refreshSessions(uid: uid)
            }
    }

    func stopSessionsListener() {
        sessionsListenerOwned?.remove()
        sessionsListenerOwned = nil
        sessionsListenerMember?.remove()
        sessionsListenerMember = nil
    }

    /// Merge owned + member sessions and publish to `scheduledSessions`
    private func refreshSessions(uid: String) {
        let db = self.db
        Task { @MainActor in
            do {
                async let ownedSnap = db.collection("sessions")
                    .whereField("ownerUid", isEqualTo: uid)
                    .order(by: "updatedAt", descending: true)
                    .getDocuments()

                async let memberSnap = db.collection("sessions")
                    .whereField("memberUids", arrayContains: uid)
                    .order(by: "updatedAt", descending: true)
                    .getDocuments()

                let (owned, member) = try await (ownedSnap, memberSnap)

                var merged: [String: StudySession] = [:]
                for doc in owned.documents + member.documents {
                    let data = doc.data()
                    if let s = mapSession(data: data) {
                        merged[doc.documentID] = s
                    }
                }
                self.scheduledSessions = Array(merged.values)
            } catch {
                print("Sessions refresh error: \(error.localizedDescription)")
            }
        }
    }

    /// Map Firestore data -> `StudySession` using your current model shape
    private func mapSession(data: [String: Any]) -> StudySession? {
        let title = (data["title"] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let safeTitle = title, !safeTitle.isEmpty else { return nil }

        let location = (data["location"] as? String) ?? "Online"

        // Accept either Timestamp or String time
        var timeText = ""
        if let ts = data["time"] as? Timestamp {
            let df = DateFormatter(); df.dateFormat = "h:mma"
            timeText = df.string(from: ts.dateValue())
        } else if let t = data["time"] as? String {
            timeText = t
        }

        let icon = (data["illustrationSystemImage"] as? String) ?? "calendar"
        let joinURL = (data["joinURL"] as? String).flatMap(URL.init(string:))

        return StudySession(
            title: safeTitle,
            time: timeText,
            location: location,
            joinURL: joinURL,
            illustrationSystemImage: icon
        )
    }

    deinit {
        profileListener?.remove()
        sessionsListenerOwned?.remove()
        sessionsListenerMember?.remove()
    }
}

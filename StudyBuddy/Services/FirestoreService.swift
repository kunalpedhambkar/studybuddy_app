// This file handles Firestore operations for managing student profiles, study sessions, and study tips.
// It provides asynchronous functions to fetch and add data to the respective Firestore collections.

import Foundation
import FirebaseFirestore
import FirebaseAuth
import FirebaseCore

final class FirestoreService {
    // Firestore database reference
    private let db = FirebaseManager.shared.db

    // MARK: - Profiles
    // Fetches all student profiles from the "profiles" collection in Firestore.
    // Returns an array of StudentProfile objects.
    func fetchProfiles() async throws -> [StudentProfile] {
        let snapshot = try await db.collection("profiles").getDocuments()
        return snapshot.documents.compactMap { doc in
            let d = doc.data()
            let id = UUID(uuidString: (d["id"] as? String) ?? "") ?? UUID()
            let name = d["name"] as? String ?? ""
            let subjects = d["subjects"] as? [String] ?? []
            let university = d["university"] as? String ?? ""
            let major = d["major"] as? String ?? ""
            let avatarSystemImage = d["avatarSystemImage"] as? String ?? "person.circle"
            let isOnline = d["isOnline"] as? Bool ?? false
            let matchScore = d["matchScore"] as? Int
            let availability = d["availability"] as? [String] ?? []
            let studyStyle = d["studyStyle"] as? String

            return StudentProfile(
                id: id,
                name: name,
                subjects: subjects,
                university: university,
                major: major,
                avatarSystemImage: avatarSystemImage,
                isOnline: isOnline,
                matchScore: matchScore,
                availability: availability,
                studyStyle: studyStyle
            )
        }
    }

    // Adds or updates a student profile document in the "profiles" collection.
    // Takes a StudentProfile object and writes its data to Firestore.
    func addProfile(_ profile: StudentProfile) async throws {
        try await db.collection("profiles").document(profile.id.uuidString).setData([
            "id": profile.id.uuidString,
            "name": profile.name,
            "subjects": profile.subjects,
            "university": profile.university,
            "major": profile.major,
            "avatarSystemImage": profile.avatarSystemImage,
            "isOnline": profile.isOnline,
            "matchScore": profile.matchScore as Any? ?? NSNull(),
            "availability": profile.availability,
            "studyStyle": profile.studyStyle as Any? ?? NSNull(),
            "updatedAt": FieldValue.serverTimestamp()
        ])
    }

    // MARK: - Sessions
    // Fetches all study sessions from the "sessions" collection in Firestore.
    // Returns an array of StudySession objects.
    func fetchSessions() async throws -> [StudySession] {
        let snapshot = try await db.collection("sessions").getDocuments()
        return snapshot.documents.compactMap { doc in
            let d = doc.data()
            let title = d["title"] as? String ?? ""
            let time = d["time"] as? String ?? ""
            let location = d["location"] as? String ?? ""
            let joinURLString = d["joinURL"] as? String
            let joinURL = joinURLString.flatMap(URL.init(string:))
            let illustrationSystemImage = d["illustrationSystemImage"] as? String ?? "leaf"

            return StudySession(
                title: title,
                time: time,
                location: location,
                joinURL: joinURL,
                illustrationSystemImage: illustrationSystemImage
            )
        }
    }

    // Adds or updates a study session document in the "sessions" collection.
    // Takes a StudySession object and writes its data to Firestore.
    func addSession(_ session: StudySession) async throws {
        try await db.collection("sessions").document(session.id.uuidString).setData([
            "id": session.id.uuidString,
            "title": session.title,
            "time": session.time,
            "location": session.location,
            "joinURL": session.joinURL?.absoluteString as Any,
            "illustrationSystemImage": session.illustrationSystemImage,
            "updatedAt": FieldValue.serverTimestamp()
        ])
    }

    // MARK: - Tips
    // Fetches all study tips from the "tips" collection in Firestore.
    // Returns an array of StudyTip objects.
    func fetchTips() async throws -> [StudyTip] {
        let snapshot = try await db.collection("tips").getDocuments()
        return snapshot.documents.compactMap { doc in
            let d = doc.data()
            let title = d["title"] as? String ?? ""
            let subtitle = d["subtitle"] as? String ?? ""
            let systemImage = d["systemImage"] as? String ?? "lightbulb"
            return StudyTip(title: title, subtitle: subtitle, systemImage: systemImage)
        }
    }

    // Adds or updates a study tip document in the "tips" collection.
    // Takes a StudyTip object and writes its data to Firestore.
    func addTip(_ tip: StudyTip) async throws {
        try await db.collection("tips").document(tip.id.uuidString).setData([
            "id": tip.id.uuidString,
            "title": tip.title,
            "subtitle": tip.subtitle,
            "systemImage": tip.systemImage,
            "updatedAt": FieldValue.serverTimestamp()
        ])
    }
}

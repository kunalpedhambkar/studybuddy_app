//
//  DevSeeder.swift
//  StudyBuddy
//
//  Created by Kunal Rajesh Pedhambkar on 15/10/2025.
//


import Foundation
import FirebaseAuth
import FirebaseFirestore

enum DevSeeder {
    /// One-time bulk seed of ~N student profiles across Melbourne universities.
    /// Safe to run multiple times; it writes new docs with random UUIDs and tags them as `seeded: true`.
    static func seedProfiles(count: Int = 100) async throws {
        let db = Firestore.firestore()
        guard Auth.auth().currentUser != nil else {
            print("⛔️ Must be signed in to seed.")
            return
        }

        // Melbourne universities (feel free to tweak)
        let universities = [
            "RMIT University",
            "The University of Melbourne",
            "Monash University",
            "Deakin University",
            "Swinburne University of Technology",
            "La Trobe University",
            "Victoria University"
        ]

        // Example majors/subjects
        let majors = [
            "Computer Science", "Information Technology", "Software Engineering",
            "Business", "Accounting", "Marketing",
            "Physics", "Mathematics", "Biology",
            "Design", "Communication", "Data Science"
        ]

        let subjectPool = [
            "Algorithms", "iOS Development", "Data Structures", "Discrete Math",
            "Databases", "Operating Systems", "Networking", "Machine Learning",
            "Linear Algebra", "Calculus", "Statistics", "UI/UX",
            "Project Management", "Finance 101", "Microeconomics", "Macroeconomics",
            "Quantum Mechanics", "Organic Chemistry", "Genetics", "Digital Systems"
        ]

        let studyStyles = [
            "Pomodoro + standups", "Concept-first, then problems",
            "Whiteboard walkthroughs", "Pair programming",
            "Flashcards & spaced repetition", "Quiet solo study"
        ]

        // Simple name parts
        let firsts = ["Ava", "Noah", "Olivia", "Ethan", "Mia", "Liam", "Sophia", "Lucas", "Amelia", "Isabella", "Jack", "Henry", "Grace", "Zara", "Leo", "Aria", "Hudson", "Chloe", "Archie", "Evie"]
        let lasts  = ["Nguyen", "Smith", "Brown", "Wilson", "Taylor", "Williams", "Martin", "Thompson", "Anderson", "White", "Harris", "Kelly", "Baker", "Wright", "Scott", "Cooper", "Young", "King", "Lee", "Walker"]

        func randomName() -> String { "\(firsts.randomElement()!) \(lasts.randomElement()!)" }
        func randomUni(index: Int) -> String { universities[index % universities.count] }
        func randomMajor() -> String { majors.randomElement()! }
        func randomSubjects() -> [String] {
            Array(subjectPool.shuffled().prefix(Int.random(in: 3...6)))
        }
        func randomAvail() -> [String] {
            let slots = ["Mon 2–4pm", "Tue 4–6pm", "Wed 10–12pm", "Thu 1–3pm", "Fri 3–5pm"]
            return Array(slots.shuffled().prefix(Int.random(in: 1...3)))
        }

        // Batch in chunks (Firestore hard-limits writes per commit)
        let batchSize = 20
        let total = max(1, count)
        var remaining = total
        var cursor = 0
        let stamp = ISO8601DateFormatter().string(from: Date())

        while remaining > 0 {
            let thisChunk = min(batchSize, remaining)
            let batch = db.batch()

            for i in 0..<thisChunk {
                let globalIndex = cursor + i
                let doc = db.collection("profiles").document() // random UUID
                let name = randomName()
                let uni  = randomUni(index: globalIndex)
                let mj   = randomMajor()
                let subs = randomSubjects()

                // Optional: DiceBear avatar (PNG; AsyncImage can render PNG)
                let seed = name.replacingOccurrences(of: " ", with: "-")
                let avatarURL = "https://api.dicebear.com/7.x/bottts/png?seed=\(seed.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? seed)&size=160"

                let data: [String: Any] = [
                    "name": name,
                    "university": uni,
                    "major": mj,
                    "subjects": subs,
                    "isOnline": Bool.random(),
                    "matchScore": Int.random(in: 70...95),
                    "availability": randomAvail(),
                    "studyStyle": studyStyles.randomElement()!,
                    "avatarURL": avatarURL,
                    "avatarStyle": "bottts",
                    "avatarSeed": seed,
                    // housekeeping
                    "seeded": true,
                    "seedBatch": stamp,
                    "createdAt": FieldValue.serverTimestamp(),
                    "updatedAt": FieldValue.serverTimestamp()
                ]

                batch.setData(data, forDocument: doc, merge: false)
            }

            try await batch.commit()
            remaining -= thisChunk
            cursor += thisChunk
        }

        print("✅ Seeded \(total) profiles across Melbourne universities.")
    }

    /// Seed study sessions docs (lightweight sample data)
    static func seedSessions(count: Int = 30) async throws {
        let db = Firestore.firestore()
        guard Auth.auth().currentUser != nil else {
            print("⛔️ Must be signed in to seed.")
            return
        }

        let titles = [
            "Math Revision", "Algorithms Sprint", "iOS Lab", "Data Structures Clinic",
            "Physics Problem Set", "Chemistry Review", "Statistics Practice",
            "Databases Workshop", "Operating Systems Q&A", "Networks Revision",
            "Linear Algebra Crash Course", "Discrete Math Prep", "UI/UX Crit",
            "Project Planning Huddle", "ML Study Jam"
        ]

        let locations = [
            "Zoom", "Microsoft Teams", "Google Meet",
            "RMIT Library — Building 80", "UniMelb Old Arts — G03",
            "Monash Library — Level 2"
        ]

        let icons = [
            "person.2", "books.vertical", "laptopcomputer", "calendar", "graduationcap", "brain.head.profile"
        ]

        let times = ["9:00am", "10:30am", "12:00pm", "1:30pm", "3:00pm", "5:00pm", "7:00pm"]

        let batchSize = 20
        var remaining = max(1, count)
        let stamp = ISO8601DateFormatter().string(from: Date())

        while remaining > 0 {
            let thisChunk = min(batchSize, remaining)
            let batch = db.batch()

            for _ in 0..<thisChunk {
                let doc = db.collection("sessions").document()
                let title = titles.randomElement()!
                let loc   = locations.randomElement()!
                let icon  = icons.randomElement()!
                let time  = times.randomElement()!
                let join  = "https://example.com/join/\(UUID().uuidString.prefix(6))"

                let data: [String: Any] = [
                    "id": doc.documentID,
                    "title": title,
                    "time": time,
                    "location": loc,
                    "joinURL": join,
                    "illustrationSystemImage": icon,
                    // housekeeping
                    "seeded": true,
                    "seedType": "session",
                    "seedBatch": stamp,
                    "createdAt": FieldValue.serverTimestamp(),
                    "updatedAt": FieldValue.serverTimestamp()
                ]

                batch.setData(data, forDocument: doc, merge: false)
            }

            try await batch.commit()
            remaining -= thisChunk
        }

        print("✅ Seeded study sessions: \(count)")
    }

    /// Seed both profiles and sessions
    static func seedAll(profiles: Int = 100, sessions: Int = 30) async throws {
        try await seedProfiles(count: profiles)
        try await seedSessions(count: sessions)
    }

    /// Optional helper to delete previously seeded docs.
    static func deleteSeeded(batch stamp: String? = nil) async throws {
        let db = Firestore.firestore()

        func delete(from collection: String) async throws {
            var q: Query = db.collection(collection).whereField("seeded", isEqualTo: true)
            if let s = stamp { q = q.whereField("seedBatch", isEqualTo: s) }
            let snap = try await q.getDocuments()
            for chunk in snap.documents.chunked(into: 20) {
                let b = db.batch()
                for d in chunk { b.deleteDocument(d.reference) }
                try await b.commit()
            }
            print("🗑️ Deleted \(snap.documents.count) seeded docs from \(collection).")
        }

        try await delete(from: "profiles")
        try await delete(from: "sessions")
    }
}

// tiny chunk helper
private extension Array {
    func chunked(into size: Int) -> [[Element]] {
        stride(from: 0, to: count, by: size).map { Array(self[$0..<Swift.min($0+size, count)]) }
    }
}

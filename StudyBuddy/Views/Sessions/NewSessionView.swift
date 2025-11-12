// This view allows users to search for and select a location on a map for their study session using MapKit.

import SwiftUI
import FirebaseAuth
import FirebaseFirestore
import MapKit
import CoreLocation

struct NewSessionView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var auth: AuthViewModel

    // Form fields
    @State private var title: String = ""                          // Title of the study session
    @State private var date: Date = .now.addingTimeInterval(60 * 60) // Date and time of the session (+1h default)
    @State private var location: String = ""                       // Location string for the session
    @State private var locationCoordinate: CLLocationCoordinate2D? = nil // Coordinate of the selected location
    @State private var joinURLString: String = ""                  // Optional join URL for online sessions
    @State private var icon: String = "calendar"                   // Icon representing the session
    @State private var participantsText: String = ""               // Comma-separated participant emails

    // UI state
    @State private var isSaving = false                             // Flag indicating if save operation is in progress
    @State private var errorText: String?                           // Optional error message to display

    private let iconChoices = [
        "person.2", "books.vertical", "laptopcomputer",
        "calendar", "graduationcap", "brain.head.profile",
        "bolt.horizontal.circle", "message", "rectangle.and.pencil.and.ellipsis"
    ]

    var body: some View {
        NavigationStack {
            Form {
                if let errorText {
                    Section {
                        Text(errorText)
                            .foregroundStyle(.red)
                            .font(.footnote)
                    }
                }

                Section("Details") {
                    TextField("Title (e.g., iOS Lab, Math Revision)", text: $title)
                        .textInputAutocapitalization(.words)

                    DatePicker("When", selection: $date, displayedComponents: [.date, .hourAndMinute])

                    TextField("Location (e.g., Zoom, B80 Library)", text: $location)
                    
                    NavigationLink {
                        MapLocationPickerView(location: $location, coordinate: $locationCoordinate)
                    } label: {
                        Label(location.isEmpty ? "Pick on Map" : "Change Location on Map", systemImage: "mappin.and.ellipse")
                    }

                    TextField("Join URL (optional)", text: $joinURLString)
                        .keyboardType(.URL)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                }

                Section("Icon") {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 12) {
                            ForEach(iconChoices, id: \.self) { sysName in
                                Button {
                                    icon = sysName
                                } label: {
                                    VStack(spacing: 6) {
                                        Image(systemName: sysName)
                                            .font(.system(size: 24, weight: .semibold))
                                            .frame(width: 44, height: 44)
                                            .foregroundStyle(icon == sysName ? .white : .primary)
                                            .background(icon == sysName ? Color.blue : Color(.tertiarySystemFill))
                                            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                                        Text(sysName)
                                            .font(.caption2)
                                            .foregroundStyle(.secondary)
                                            .lineLimit(1)
                                            .frame(width: 64)
                                    }
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(.vertical, 4)
                    }
                }

                Section("Participants") {
                    TextField("Emails (comma-separated)", text: $participantsText)
                        .keyboardType(.emailAddress)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()

                    // Quick preview of parsed emails as chips
                    let emails = parsedEmails(from: participantsText)
                    if !emails.isEmpty {
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 6) {
                                ForEach(emails, id: \.self) { e in
                                    Text(e)
                                        .font(.caption)
                                        .padding(.horizontal, 8)
                                        .padding(.vertical, 4)
                                        .background(Color(.tertiarySystemFill))
                                        .clipShape(Capsule())
                                }
                            }
                            .padding(.vertical, 4)
                        }
                    }

                    Text("Enter up to 10 emails. We'll add them as members if they have a StudyBuddy profile.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
            .scrollDismissesKeyboard(.interactively)
            .navigationTitle("New Session")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Save") {
                        Task { await save() }
                    }
                    .disabled(!canSave || isSaving)
                }
            }
            .safeAreaInset(edge: .bottom) {
                Button {
                    Task { await save() }
                } label: {
                    HStack {
                        if isSaving { ProgressView() } else { Image(systemName: "checkmark.circle.fill") }
                        Text(isSaving ? "Saving…" : "Save Session").fontWeight(.semibold)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(canSave && !isSaving ? Color.blue : Color.gray.opacity(0.3))
                    .foregroundStyle(.white)
                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .padding(.horizontal)
                }
                .disabled(!canSave || isSaving)
                .background(.ultraThinMaterial)
            }
        }
    }

    // MARK: - Validation

    private var canSave: Bool {
        !title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        !location.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    // MARK: - Save

    private func save() async {
        guard let currentUser = Auth.auth().currentUser else {
            errorText = "You need to be signed in."
            return
        }
        isSaving = true
        errorText = nil

        // Keep your existing model shape: time is a String
        let timeString = timeFormatter.string(from: date)

        // Firestore doc
        let db = Firestore.firestore()
        let doc = db.collection("sessions").document()

        // University from Firestore profile (do not rely on AuthViewModel dynamic members)
        let university: String = await {
            var uni = ""
            do {
                let meDoc = try await db.collection("profiles").document(currentUser.uid).getDocument()
                uni = (meDoc.data()? ["university"] as? String ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
            } catch {
                // ignore and keep uni = ""
            }
            return uni
        }()

        // Resolve member emails -> uids & names (max 10 per Firestore whereIn)
        let memberEmails = parsedEmails(from: participantsText)
        var memberUids: [String] = []
        var memberNames: [String] = []
        if !memberEmails.isEmpty {
            do {
                let result = try await resolveMemberEmails(memberEmails, db: db)
                memberUids = result.uids
                memberNames = result.names
            } catch {
                // Non-fatal: continue without members
            }
        }
        // Ensure the owner is also a member for convenience
        if !memberUids.contains(currentUser.uid) {
            memberUids.append(currentUser.uid)
        }

        // Normalize joinURL (optional)
        let joinURL = joinURLString.trimmingCharacters(in: .whitespacesAndNewlines)
        let joinURLOrNil: String? = joinURL.isEmpty ? nil : joinURL

        let payload: [String: Any] = [
            "id": doc.documentID,
            "title": title.trimmingCharacters(in: .whitespacesAndNewlines),
            "time": timeString,                             // String for compatibility with your model/UI
            "location": location.trimmingCharacters(in: .whitespacesAndNewlines),
            "locationLat": locationCoordinate?.latitude as Any,
            "locationLng": locationCoordinate?.longitude as Any,
            "joinURL": joinURLOrNil as Any,
            "illustrationSystemImage": icon,
            // helpful metadata
            "ownerUid": currentUser.uid,
            "memberUids": memberUids,
            "memberDisplayNames": memberNames,
            "university": university,
            "createdAt": FieldValue.serverTimestamp(),
            "updatedAt": FieldValue.serverTimestamp()
        ]

        do {
            try await doc.setData(payload, merge: false)
            await MainActor.run { dismiss() }
        } catch {
            await MainActor.run {
                errorText = "Could not save session: \(error.localizedDescription)"
                isSaving = false
            }
        }
    }

    private var timeFormatter: DateFormatter {
        let f = DateFormatter()
        f.dateFormat = "EEE, d MMM h:mm a"
        return f
    }

    // MARK: - Participants helpers
    private func parsedEmails(from text: String) -> [String] {
        text
            .split(whereSeparator: { ", \n\t".contains($0) })
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() }
            .filter { !$0.isEmpty }
    }

    private func resolveMemberEmails(_ emails: [String], db: Firestore) async throws -> (uids: [String], names: [String]) {
        // Firestore whereIn supports up to 10 entries
        let chunk = Array(emails.prefix(10))
        guard !chunk.isEmpty else { return ([], []) }
        let snap = try await db.collection("profiles").whereField("email", in: chunk).getDocuments()
        var uids: [String] = []
        var names: [String] = []
        for doc in snap.documents {
            uids.append(doc.documentID)
            if let name = doc.data()["name"] as? String { names.append(name) }
        }
        return (uids, names)
    }
}

private struct MapLocationPickerView: View {
    // Pin is an annotation model used to mark a selected coordinate on the map
    private struct Pin: Identifiable {
        let id = UUID()
        let coordinate: CLLocationCoordinate2D
    }
    @Environment(\.dismiss) private var dismiss
    @Binding var location: String                                       // Bound location string to update with selection
    @Binding var coordinate: CLLocationCoordinate2D?                    // Bound coordinate to update with selection

    @State private var searchText: String = ""                          // Current search query entered by user
    @State private var results: [MKMapItem] = []                        // Search results returned from MapKit
    @State private var region: MKCoordinateRegion = .init(center: CLLocationCoordinate2D(latitude: -37.8136, longitude: 144.9631), span: .init(latitudeDelta: 0.12, longitudeDelta: 0.12)) // Map region centered on Melbourne by default

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                // Map display showing current selected coordinate as a pin annotation
                Map(coordinateRegion: $region, annotationItems: coordinate.map { [ Pin(coordinate: $0) ] } ?? []) { pin in
                    MapMarker(coordinate: pin.coordinate)
                }
                .frame(height: 220)

                // List of search results below the map allowing user to select a location
                List(results, id: \.self) { item in
                    Button {
                        applySelection(item)
                    } label: {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(item.name ?? "Unnamed")
                                .font(.headline)
                            Text(item.placemark.title ?? "")
                                .font(.footnote)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
                .listStyle(.plain)
            }
            // Search bar integrated into the navigation bar for location queries
            .searchable(text: $searchText, placement: .navigationBarDrawer(displayMode: .automatic))
            // Triggers a new search whenever the search text changes
            .onChange(of: searchText) { _, new in
                Task { await performSearch(for: new) }
            }
            .navigationTitle("Choose Location")
            // .toolbar { ... } with Cancel button removed
        }
    }

    // Queries MapKit for nearby places matching the search query and updates the results list
    private func performSearch(for query: String) async {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { results = []; return }
        let req = MKLocalSearch.Request()
        req.naturalLanguageQuery = trimmed
        req.region = region
        let search = MKLocalSearch(request: req)
        do {
            let resp = try await search.start()
            await MainActor.run {
                results = resp.mapItems
                // Update map region to center on the first search result, if available
                if let first = resp.mapItems.first?.placemark.coordinate {
                    region.center = first
                }
            }
        } catch {
            // On error, clear results
            await MainActor.run { results = [] }
        }
    }

    // Updates the bound location and coordinate with the selected map item, then dismisses the view
    private func applySelection(_ item: MKMapItem) {
        let name = item.name ?? ""
        let full = item.placemark.title ?? name
        location = full.isEmpty ? name : full
        coordinate = item.placemark.coordinate
        if let c = coordinate {
            region.center = c
        }
        dismiss()
    }
}

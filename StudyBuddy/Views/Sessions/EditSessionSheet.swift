// This view allows users to edit an existing study session’s details,
// including title, date, location, join link, participants, and icon.

import SwiftUI
import MapKit
import CoreLocation
import FirebaseFirestore
import FirebaseAuth

struct EditSessionSheet: View {
    @Environment(\.dismiss) private var dismiss
    let docId: String

    // State variables for session details and UI state
    @State var title: String
    @State private var date: Date = .now.addingTimeInterval(60 * 60)
    @State var time: String
    @State var location: String
    @State var joinLink: String
    @State var icon: String

    @State private var isSaving = false
    @State private var errorText: String?
    @FocusState private var focusedField: Field?

    // Enum to track focused input field
    private enum Field: Hashable { case title, time, location, join }
    
    // Available icon choices for the session
    private let iconChoices = [
        "person.2", "books.vertical", "laptopcomputer",
        "calendar", "graduationcap", "brain.head.profile",
        "bolt.horizontal.circle", "message", "rectangle.and.pencil.and.ellipsis"
    ]

    // Map state for location picker (defaults to Melbourne CBD)
    @State private var region = MKCoordinateRegion(
        center: CLLocationCoordinate2D(latitude: -37.8136, longitude: 144.9631),
        span: MKCoordinateSpan(latitudeDelta: 0.05, longitudeDelta: 0.05)
    )
    @State private var locationCoordinate: CLLocationCoordinate2D? = nil

    // Participants as comma-separated emails
    @State private var participantsText: String = ""

    // Initializer sets initial state from the passed session object
    init(docId: String, session: StudySession) {
        self.docId = docId
        _title = State(initialValue: session.title)
        if let parsed = Self.timeFormatter.date(from: session.time) {
            _date = State(initialValue: parsed)
        } else {
            _date = State(initialValue: .now.addingTimeInterval(60 * 60))
        }
        _time = State(initialValue: session.time)
        _location = State(initialValue: session.location)
        _joinLink = State(initialValue: session.joinURL?.absoluteString ?? "")
        _icon = State(initialValue: session.illustrationSystemImage)
        // region: keep as default (no lat/lng in model)
    }

    var body: some View {
        NavigationStack {
            Form {
                // Show error message if present
                if let errorText {
                    Section { Text(errorText).foregroundStyle(.red) }
                }
                // Session details section
                Section("Details") {
                    TextField("Title", text: $title)
                        .textInputAutocapitalization(.words)
                        .autocorrectionDisabled()
                        .focused($focusedField, equals: .title)

                    DatePicker("When", selection: $date, displayedComponents: [.date, .hourAndMinute])

                    TextField("Location", text: $location)
                        .textInputAutocapitalization(.words)
                        .autocorrectionDisabled()
                        .focused($focusedField, equals: .location)

                    // Navigation link to map location picker
                    NavigationLink {
                        EditMapLocationPickerView(location: $location, coordinate: $locationCoordinate)
                    } label: {
                        Label(location.isEmpty ? "Pick on Map" : "Change Location on Map", systemImage: "mappin.and.ellipse")
                    }

                    TextField("Join URL (optional)", text: $joinLink)
                        .keyboardType(.URL)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .focused($focusedField, equals: .join)
                }

                participantsSection

                // Icon selection section
                Section("Icon") {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 12) {
                            ForEach(iconChoices, id: \.self) { sysName in
                                Button {
                                    icon = sysName
                                } label: {
                                    // Displays the system icon for each available session icon option
                                    Image(systemName: sysName)
                                        .font(.system(size: 22, weight: .semibold))
                                        .frame(width: 40, height: 40)
                                        .foregroundStyle(icon == sysName ? .white : .primary)
                                        .background(icon == sysName ? Color.blue : Color(.tertiarySystemFill))
                                        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(.vertical, 4)
                    }
                }
            }
            .navigationTitle("Edit Session")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Save") { Task { await save() } }
                        .disabled(!canSave || isSaving)
                }
            }
            .scrollContentBackground(.hidden)
            .background(Color(.systemGroupedBackground))
            .scrollDismissesKeyboard(.interactively)
            // Bottom save button with loading indicator
            .safeAreaInset(edge: .bottom) {
                Button {
                    Task { await save() }
                } label: {
                    HStack {
                        if isSaving { ProgressView() } else { Image(systemName: "checkmark.circle.fill") }
                        Text(isSaving ? "Saving…" : "Save Changes").fontWeight(.semibold)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(canSave ? Color.blue : Color.gray.opacity(0.3))
                    .foregroundStyle(.white)
                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .padding(.horizontal)
                }
                .disabled(!canSave)
                .background(.ultraThinMaterial)
            }
        }
    }

    // Participants input and display section
    @ViewBuilder
    private var participantsSection: some View {
        Section {
            TextField("Emails (comma-separated)", text: $participantsText)
                .textInputAutocapitalization(.never)
                .keyboardType(.emailAddress)
                .autocorrectionDisabled()

            // Show entered emails as capsules
            if !currentEmails.isEmpty {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(currentEmails, id: \.self) { e in
                            Text(e)
                                .font(.caption)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 4)
                                .background(Color(.tertiarySystemFill))
                                .clipShape(Capsule())
                        }
                    }
                    .padding(.vertical, 6)
                }
            }

            Text("Add classmates by email. We’ll include them in this session if they have profiles.")
                .font(.footnote)
                .foregroundStyle(.secondary)
        } header: {
            Text("Participants")
        }
    }

    // Validation to enable save button
    private var canSave: Bool {
        !title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        !time.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        !location.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        !isSaving
    }

    private var currentEmails: [String] { parsedEmails(from: participantsText) }

    // Parse emails from CSV input
    private func parsedEmails(from csv: String) -> [String] {
        csv.split(separator: ",")
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
    }

    // Resolve emails to user UIDs and display names from Firestore
    private func resolveMemberEmails(_ emails: [String], db: Firestore) async throws -> (uids: [String], names: [String]) {
        guard !emails.isEmpty else { return ([], []) }
        var uids: [String] = []
        var names: [String] = []
        let chunks = stride(from: 0, to: emails.count, by: 10).map { Array(emails[$0..<min($0+10, emails.count)]) }
        for chunk in chunks {
            let snap = try await db.collection("profiles").whereField("email", in: chunk).getDocuments()
            for doc in snap.documents {
                let data = doc.data()
                if let uid = data["uid"] as? String { uids.append(uid) }
                if let dn = data["displayName"] as? String ?? data["name"] as? String { names.append(dn) }
            }
        }
        return (uids, names)
    }

    // Date formatter for session time display and parsing
    private static var timeFormatter: DateFormatter {
        let f = DateFormatter()
        f.dateFormat = "EEE, d MMM h:mm a"
        return f
    }

    // Save updated session data to Firestore
    private func save() async {
        let db = Firestore.firestore()
        isSaving = true
        errorText = nil

        let timeString = Self.timeFormatter.string(from: date)

        var payload: [String: Any] = [
            "title": title.trimmingCharacters(in: .whitespacesAndNewlines),
            "time": timeString,
            "location": location.trimmingCharacters(in: .whitespacesAndNewlines),
            "illustrationSystemImage": icon.trimmingCharacters(in: .whitespacesAndNewlines),
            "updatedAt": FieldValue.serverTimestamp(),
        ]

        if let url = URL(string: joinLink), !joinLink.isEmpty {
            payload["joinURL"] = url.absoluteString
        } else {
            payload["joinURL"] = FieldValue.delete()
        }

        if let coord = locationCoordinate {
            payload["locationLat"] = coord.latitude
            payload["locationLng"] = coord.longitude
        }

        let emails = parsedEmails(from: participantsText)
        if !emails.isEmpty {
            do {
                var (uids, names) = try await resolveMemberEmails(emails, db: db)
                if let me = Auth.auth().currentUser?.uid { if !uids.contains(me) { uids.append(me) } }
                if !uids.isEmpty { payload["memberUids"] = uids }
                if !names.isEmpty { payload["memberDisplayNames"] = names }
            } catch {
                errorText = error.localizedDescription
                isSaving = false
                return
            }
        }

        do {
            try await db.collection("sessions").document(docId).updateData(payload)
            isSaving = false
            dismiss()
        } catch {
            errorText = error.localizedDescription
            isSaving = false
            print("Edit session update error: \(error.localizedDescription)")
        }
    }
}

private struct EditMapLocationPickerView: View {
    private struct Pin: Identifiable { let id = UUID(); let coordinate: CLLocationCoordinate2D }

    @Environment(\.dismiss) private var dismiss
    @Binding var location: String
    @Binding var coordinate: CLLocationCoordinate2D?

    @State private var searchText: String = ""
    @State private var results: [MKMapItem] = []
    @State private var region: MKCoordinateRegion = .init(
        center: CLLocationCoordinate2D(latitude: -37.8136, longitude: 144.9631),
        span: .init(latitudeDelta: 0.12, longitudeDelta: 0.12)
    ) // Melbourne default

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                Map(
                    coordinateRegion: $region,
                    annotationItems: coordinate.map { [ Pin(coordinate: $0) ] } ?? []
                ) { pin in
                    MapMarker(coordinate: pin.coordinate)
                }
                .frame(height: 220)

                List(results, id: \.self) { item in
                    Button { applySelection(item) } label: {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(item.name ?? "Unnamed").font(.headline)
                            Text(item.placemark.title ?? "")
                                .font(.footnote)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
                .listStyle(.plain)
            }
            .searchable(text: $searchText, placement: .navigationBarDrawer(displayMode: .automatic))
            .onChange(of: searchText) { _, new in
                Task { await performSearch(for: new) }
            }
            .navigationTitle("Choose Location")
        }
    }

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
                if let first = resp.mapItems.first?.placemark.coordinate { region.center = first }
            }
        } catch { await MainActor.run { results = [] } }
    }

    private func applySelection(_ item: MKMapItem) {
        let name = item.name ?? ""
        let full = item.placemark.title ?? name
        location = full.isEmpty ? name : full
        coordinate = item.placemark.coordinate
        if let c = coordinate { region.center = c }
        dismiss()
    }
}

#if DEBUG
import Foundation

extension StudentProfile {
    init(
        testName name: String,
        subjects: [String],
        university: String,
        major: String,
        availability: [String],
        avatarSystemImage: String = "person",
        isOnline: Bool = true
    ) {
        self.id = UUID()
        self.name = name
        self.subjects = subjects
        self.university = university
        self.major = major
        self.availability = availability
        self.avatarSystemImage = avatarSystemImage
        self.isOnline = isOnline
    }
}
#endif

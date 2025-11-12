//  Created by Kunal Rajesh Pedhambkar on 16/10/2025.
//
// This SwiftUI view displays a user row with avatar, name, email, and university information for the StudyBuddy app.

import SwiftUI

struct UserRowView: View {
    let user: AppUserProfile
    
    var body: some View {
        HStack(spacing: 12) {
            // Avatar section
            // Loads and displays the user's avatar image asynchronously or shows a placeholder if unavailable
            if let avatarURL = user.photoURL, let url = URL(string: avatarURL) {
                AsyncImage(url: url) { image in
                    image
                        .resizable()
                        .scaledToFill()
                } placeholder: {
                    defaultAvatar
                }
                .frame(width: 50, height: 50)
                .clipShape(Circle())
            } else {
                // Show default avatar if no photo URL
                defaultAvatar
            }
            
            // User details section
            // Displays user's display name, email, and university information
            VStack(alignment: .leading, spacing: 4) {
                Text(user.displayName ?? "John Doe/Jane Doe")
                    .font(.headline)
                
                Text(user.email ?? "value")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                
                Text(user.university!)
                    .font(.caption)
                    .foregroundColor(.blue)
            }
            
            Spacer()
            
            // Chevron icon indicating navigation
            Image(systemName: "chevron.right")
                .foregroundColor(.gray)
                .font(.caption)
        }
        .padding(.vertical, 8)
    }
    
    // Provides a fallback avatar view when no photo URL exists
    private var defaultAvatar: some View {
        ZStack {
            Circle()
                .fill(Color.blue.opacity(0.2))
            
            Text(user.displayName!.prefix(2).uppercased())
                .font(.headline)
                .foregroundColor(.blue)
        }
        .frame(width: 50, height: 50)
    }
}

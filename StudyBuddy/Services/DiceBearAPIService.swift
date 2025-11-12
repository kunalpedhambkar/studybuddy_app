// Utility for generating avatar URLs using the DiceBear API.

import Foundation

// Enum defining available avatar styles supported by DiceBear API.
enum DiceBearAPIService: String, CaseIterable {
    case initials, identicon, bottts, shapes, thumbs

    // Lightweight service wrapper so callers can use DiceBearAPIService.shared.avatarURL(...)
    struct Service {
        // Generates an avatar URL string for a given seed, style, and size.
        func avatarURL(for seed: String, style: DiceBearAPIService = .bottts, size: Int = 128) -> String? {
            AvatarService.url(style: style, seed: seed, size: size)?.absoluteString
        }
    }

    // Shared instance of the Service for easy access.
    static let shared = Service()

    // Optional static helper method to generate avatar URL without accessing shared instance.
    static func avatarURL(for seed: String, style: DiceBearAPIService = .bottts, size: Int = 128) -> String? {
        AvatarService.url(style: style, seed: seed, size: size)?.absoluteString
    }
}

// Helper struct to construct avatar URLs using DiceBear API parameters.
enum AvatarService {
    // Constructs a URL for the avatar image using the specified style, seed, and size.
    // Parameters:
    // - style: Avatar style (e.g., bottts, identicon).
    // - seed: Unique string to generate consistent avatars.
    // - size: Pixel dimensions of the avatar image.
    // The URL includes parameters such as:
    // - radius: Controls corner rounding of the avatar.
    // - backgroundType: Sets the background style (e.g., gradientLinear).
    // - size: Specifies the output image size.
    static func url(style: DiceBearAPIService, seed: String, size: Int = 128) -> URL? {
        let safeSeed = seed.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? "seed" // Encode seed for URL safety
        // Construct the full DiceBear API URL for PNG avatar with specified options
        let url = "https://api.dicebear.com/9.x/\(style.rawValue)/png?seed=\(safeSeed)&radius=50&backgroundType=gradientLinear&size=\(size)"
        return URL(string: url)
    }
}

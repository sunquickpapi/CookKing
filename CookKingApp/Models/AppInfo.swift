import Foundation

/// Contact details shown in Help & Support and used by Leave Feedback.
enum AppInfo {
    // TODO: replace with a real address before sharing the app.
    static let supportEmail = "support@cookkingapp.com"
    static let website = "www.cookkingapp.com"

    /// TheMealDB's free test key, allowed for development and education.
    /// Before releasing on the App Store, become a supporter at
    /// themealdb.com and put the key you receive here.
    static let mealDBKey = "1"

    static func feedbackURL(message: String) -> URL? {
        var components = URLComponents()
        components.scheme = "mailto"
        components.path = supportEmail
        components.queryItems = [
            URLQueryItem(name: "subject", value: "Cook King feedback"),
            URLQueryItem(name: "body", value: message)
        ]
        return components.url
    }
}

import Foundation

/// Contact details shown in Help & Support and used by Leave Feedback.
enum AppInfo {
    // TODO: replace with a real address before sharing the app.
    static let supportEmail = "support@cookkingapp.com"
    static let website = "www.cookkingapp.com"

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

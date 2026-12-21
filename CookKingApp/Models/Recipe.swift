import Foundation

struct Recipe: Codable, Identifiable, Hashable {
    let id: String
    let name: String
    /// Other names people may search for, such as "Asam Laksa".
    let aliases: [String]
    let image: String
    let cuisines: [String]
    /// Times of day this dish suits.
    let meals: [MealTime]
    let minutes: Int
    let description: String
    /// File name of the 3D model, if this dish has one.
    let modelFile: String?
    let servings: [Serving]

    /// Time and cuisine, such as "50 min • Thai".
    var summary: String { "\(minutes) min • \(cuisines.joined(separator: ", "))" }

    func matches(_ query: String) -> Bool {
        let query = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty else { return true }
        return ([name] + aliases).contains { $0.localizedCaseInsensitiveContains(query) }
    }
}

enum MealTime: String, Codable, CaseIterable {
    case breakfast, lunch, dinner

    var title: String { rawValue.capitalized }

    /// The next meal at this time of day. Late night counts as dinner.
    init(date: Date, calendar: Calendar = .current) {
        switch calendar.component(.hour, from: date) {
        case 5..<11: self = .breakfast
        case 11..<16: self = .lunch
        default: self = .dinner
        }
    }
}

/// The ingredients and method for one number of people.
struct Serving: Codable, Hashable {
    let pax: Int?
    let ingredients: [IngredientGroup]
    let method: [String]
}

struct IngredientGroup: Codable, Hashable {
    let title: String?
    let items: [String]
}

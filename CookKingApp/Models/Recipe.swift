import Foundation

struct Recipe: Codable, Identifiable, Hashable {
    let id: String
    let name: String
    /// Other names people may search for, such as "Asam Laksa".
    let aliases: [String]
    let image: String
    let cuisines: [String]
    let minutes: Int
    let rating: Int
    let description: String
    /// File name of the 3D model, if this dish has one.
    let modelFile: String?
    let servings: [Serving]

    func matches(_ query: String) -> Bool {
        let query = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty else { return true }
        return ([name] + aliases).contains { $0.localizedCaseInsensitiveContains(query) }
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

import Foundation

/// A dish in a TheMealDB list, before its full recipe is downloaded.
struct MealSummary: Identifiable, Hashable {
    /// Matches the `id` of the full `Recipe`.
    let id: String
    let name: String
    let imageURL: URL?
}

/// Talks to TheMealDB (themealdb.com), a free online recipe database.
enum MealDB {
    static let idPrefix = "mealdb-"

    enum Failure: Error {
        case notFound
    }

    private static var base: URL {
        URL(string: "https://www.themealdb.com/api/json/v1/\(AppInfo.mealDBKey)/")!
    }

    // MARK: Requests

    /// Every cuisine, such as "Malaysian" or "Thai", in alphabetical order.
    static func cuisines() async throws -> [String] {
        try await fetch("list.php", ["a": "list"]).compactMap { text($0["strArea"]) }.sorted()
    }

    static func dishes(cuisine: String) async throws -> [MealSummary] {
        try await fetch("filter.php", ["a": cuisine]).compactMap(summary)
    }

    static func search(_ name: String) async throws -> [MealSummary] {
        try await fetch("search.php", ["s": name]).compactMap(summary)
    }

    /// Downloads the full recipe. `id` is a recipe id such as "mealdb-53050".
    static func recipe(id: String) async throws -> Recipe {
        let number = id.hasPrefix(idPrefix) ? String(id.dropFirst(idPrefix.count)) : id
        guard let meal = try await fetch("lookup.php", ["i": number]).first,
              let recipe = recipe(from: meal)
        else { throw Failure.notFound }
        return recipe
    }

    private static func fetch(_ path: String, _ query: [String: String]) async throws -> [[String: String?]] {
        var components = URLComponents(url: base.appending(path: path), resolvingAgainstBaseURL: false)!
        components.queryItems = query.map { URLQueryItem(name: $0.key, value: $0.value) }
        let (data, response) = try await URLSession.shared.data(from: components.url!)
        if let http = response as? HTTPURLResponse, !(200..<300).contains(http.statusCode) {
            throw URLError(.badServerResponse)
        }
        return try decode(data)
    }

    // MARK: Reading the answers

    /// TheMealDB sends `{"meals": null}` when nothing matches.
    static func decode(_ data: Data) throws -> [[String: String?]] {
        struct Response: Decodable { let meals: [[String: String?]]? }
        return try JSONDecoder().decode(Response.self, from: data).meals ?? []
    }

    static func summary(from meal: [String: String?]) -> MealSummary? {
        guard let id = text(meal["idMeal"]), let name = text(meal["strMeal"]) else { return nil }
        return MealSummary(id: idPrefix + id, name: name, imageURL: url(meal["strMealThumb"]))
    }

    static func recipe(from meal: [String: String?]) -> Recipe? {
        guard let item = summary(from: meal) else { return nil }
        let ingredients = (1...20).compactMap { number -> String? in
            guard let name = text(meal["strIngredient\(number)"]) else { return nil }
            let amount = text(meal["strMeasure\(number)"]) ?? ""
            return "\(amount) \(name)".trimmingCharacters(in: .whitespaces)
        }
        let category = text(meal["strCategory"])
        return Recipe(
            id: item.id,
            name: item.name,
            aliases: [],
            image: "",
            imageURL: item.imageURL,
            cuisines: [text(meal["strArea"]) ?? "World"],
            meals: [],
            minutes: nil,
            description: category.map { "A \($0.lowercased()) dish." } ?? "",
            modelFile: nil,
            servings: [Serving(
                pax: nil,
                ingredients: ingredients.isEmpty ? [] : [IngredientGroup(title: nil, items: ingredients)],
                method: steps(from: text(meal["strInstructions"]) ?? ""))],
            sourceURL: url(meal["strSource"]),
            videoURL: url(meal["strYoutube"]))
    }

    /// Splits the instructions into steps. Most use one line per step; some
    /// add "STEP 1" headings or numbers, and some are one long paragraph.
    static func steps(from instructions: String) -> [String] {
        let heading = #/^(?:step\s*)?\d+\s*[.:)\-]?$/#.ignoresCase()
        let number = #/^(?:step\s*)?\d+\s*[.:)\-]\s+/#.ignoresCase()
        var lines = instructions
            .components(separatedBy: .newlines)
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty && $0.wholeMatch(of: heading) == nil }
            .map { $0.replacing(number, with: "") }
            .filter { !$0.isEmpty }

        // One long paragraph becomes steps of about two sentences each.
        if lines.count == 1, lines[0].count > 300 {
            let sentences = lines[0]
                .replacing(#/([.!?])\s+(?=[A-Z])/#) { "\($0.1)\n" }
                .split(separator: "\n")
                .map(String.init)
            lines = stride(from: 0, to: sentences.count, by: 2).map {
                sentences[$0..<min($0 + 2, sentences.count)].joined(separator: " ")
            }
        }
        return lines.isEmpty ? ["No instructions were given for this dish."] : lines
    }

    private static func text(_ value: String??) -> String? {
        guard let value = value ?? nil else { return nil }
        let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }

    private static func url(_ value: String??) -> URL? {
        text(value).flatMap(URL.init(string:))
    }
}

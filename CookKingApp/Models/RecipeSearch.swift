import Foundation

/// The filters on the Search page.
struct SearchFilters: Equatable {
    enum Sort: String, CaseIterable, Identifiable {
        case relevance = "Best Match", quickest = "Quickest", name = "A–Z"
        var id: String { rawValue }
    }

    var cuisine: String?
    var meal: MealTime?
    /// Longest cooking time, in minutes.
    var maxMinutes: Int?
    var sort: Sort = .relevance

    /// True when something narrows the list. Sorting alone doesn't count.
    var isActive: Bool { cuisine != nil || meal != nil || maxMinutes != nil }

    var count: Int { [cuisine != nil, meal != nil, maxMinutes != nil].filter { $0 }.count }

    static let timeChoices = [15, 20, 30, 45, 60]
}

/// One search result, and why it matched when it isn't obvious from the name.
struct SearchMatch: Identifiable, Hashable {
    let recipe: Recipe
    let score: Int
    /// Such as "Has: 2 cloves garlic", when the dish matched by an ingredient.
    let reason: String?

    var id: String { recipe.id }
}

enum RecipeSearch {
    /// Recipes that match the words and filters, best first.
    ///
    /// Each word must match the name, another name, the cuisine or an
    /// ingredient. A name that starts with the words ranks highest.
    static func results(in recipes: [Recipe], query: String, filters: SearchFilters) -> [SearchMatch] {
        let words = query.lowercased()
            .split(whereSeparator: { !$0.isLetter && !$0.isNumber })
            .map(String.init)

        let matches: [SearchMatch] = recipes.compactMap { recipe in
            guard passes(recipe, filters) else { return nil }
            guard !words.isEmpty else { return SearchMatch(recipe: recipe, score: 0, reason: nil) }

            var total = 0
            var reason: String?
            for word in words {
                guard let (score, why) = score(word, recipe) else { return nil }
                total += score
                if reason == nil { reason = why }
            }
            let name = recipe.name.lowercased()
            if name.hasPrefix(query.lowercased().trimmingCharacters(in: .whitespaces)) { total += 50 }
            return SearchMatch(recipe: recipe, score: total, reason: reason)
        }

        switch filters.sort {
        case .relevance:
            return matches.sorted {
                $0.score != $1.score ? $0.score > $1.score
                    : $0.recipe.name.localizedCaseInsensitiveCompare($1.recipe.name) == .orderedAscending
            }
        case .quickest:
            return matches.sorted { ($0.recipe.minutes ?? .max) < ($1.recipe.minutes ?? .max) }
        case .name:
            return matches.sorted {
                $0.recipe.name.localizedCaseInsensitiveCompare($1.recipe.name) == .orderedAscending
            }
        }
    }

    static func passes(_ recipe: Recipe, _ filters: SearchFilters) -> Bool {
        if let cuisine = filters.cuisine, !recipe.cuisines.contains(cuisine) { return false }
        if let meal = filters.meal, !recipe.meals.contains(meal) { return false }
        if let most = filters.maxMinutes {
            guard let minutes = recipe.minutes, minutes <= most else { return false }
        }
        return true
    }

    /// How well one word matches, or nil if it doesn't.
    private static func score(_ word: String, _ recipe: Recipe) -> (Int, String?)? {
        let nameWords = words(in: recipe.name)
        if nameWords.first?.hasPrefix(word) == true { return (100, nil) }
        if nameWords.contains(where: { $0.hasPrefix(word) }) { return (80, nil) }
        if recipe.name.lowercased().contains(word) { return (60, nil) }
        if recipe.aliases.contains(where: { $0.lowercased().contains(word) }) {
            return (50, recipe.aliases.first { $0.lowercased().contains(word) }.map { "Also called \($0)" })
        }
        if recipe.cuisines.contains(where: { $0.lowercased().hasPrefix(word) }) { return (40, nil) }
        guard word.count >= 3 else { return nil }
        let ingredients = recipe.servings.first?.ingredients.flatMap(\.items) ?? []
        if let line = ingredients.first(where: { words(in: $0).contains { $0.hasPrefix(word) } }) {
            return (20, "Has: \(short(line, showing: word))")
        }
        return nil
    }

    /// Search words that start with what's typed, such as "laksa" for "lak".
    static func suggestions(for query: String, in recipes: [Recipe], limit: Int = 5) -> [String] {
        let typed = query.lowercased().trimmingCharacters(in: .whitespaces)
        guard typed.count >= 2, let last = typed.split(separator: " ").last.map(String.init) else { return [] }
        let before = typed.dropLast(last.count)

        var counts: [String: Int] = [:]
        for recipe in recipes {
            var vocabulary = Set(words(in: recipe.name) + recipe.cuisines.map { $0.lowercased() })
            for line in recipe.servings.first?.ingredients.flatMap(\.items) ?? [] {
                let key = ShoppingList.simplify(ShoppingList.splitAmount(line).name)
                if key.count <= 16, !key.contains(" or ") { vocabulary.insert(key) }
            }
            for word in vocabulary where word.hasPrefix(last) && word != last && word.count >= 3 {
                counts[word, default: 0] += 1
            }
        }
        return counts.sorted { $0.value != $1.value ? $0.value > $1.value : $0.key < $1.key }
            .prefix(limit)
            .map { before + $0.key }
    }

    /// Where the typed words appear in `name`, for bold highlighting.
    static func highlights(in name: String, query: String) -> [Range<String.Index>] {
        let words = query.split(whereSeparator: \.isWhitespace).map(String.init)
        var ranges: [Range<String.Index>] = []
        for word in words where word.count >= 1 {
            var start = name.startIndex
            while let found = name.range(of: word, options: [.caseInsensitive, .diacriticInsensitive],
                                         range: start..<name.endIndex) {
                // Only the start of a word, so "an" doesn't light up the middle of "Hainanese".
                if found.lowerBound == name.startIndex || !name[name.index(before: found.lowerBound)].isLetter {
                    ranges.append(found)
                }
                start = found.upperBound
            }
        }
        return ranges
    }

    private static func words(in text: String) -> [String] {
        text.lowercased().split(whereSeparator: { !$0.isLetter }).map(String.init)
    }

    /// The ingredient without notes in brackets, unless the word is in the notes.
    private static func short(_ line: String, showing word: String) -> String {
        var text = line
        if let cut = text.firstIndex(where: { $0 == "(" || $0 == "," }),
           text[..<cut].lowercased().contains(word) {
            text = String(text[..<cut])
        }
        text = text.trimmingCharacters(in: .whitespaces)
        return text.count > 40 ? String(text.prefix(38)) + "…" : text
    }
}

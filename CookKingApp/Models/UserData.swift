import Foundation
import Observation

struct Note: Codable, Identifiable, Hashable {
    var id = UUID()
    let text: String
    var date = Date()
}

struct MealPlan: Codable, Identifiable, Hashable {
    var id = UUID()
    let recipeID: String
    let date: Date
}

struct Profile: Codable, Hashable {
    var name = ""
    var email = ""
    var phone = ""
}

/// Everything the user creates or chooses. Each change is saved on the device.
@Observable
final class UserData {
    private(set) var favoriteIDs: [String] { didSet { save(favoriteIDs, "favorites") } }
    private(set) var ratings: [String: Int] { didSet { save(ratings, "ratings") } }
    private(set) var notes: [Note] { didSet { save(notes, "notes") } }
    private(set) var mealPlans: [MealPlan] { didSet { save(mealPlans, "mealPlans") } }
    private(set) var searchHistory: [String] { didSet { save(searchHistory, "searchHistory") } }
    var profile: Profile { didSet { save(profile, "profile") } }
    var isDarkModeOn: Bool { didSet { save(isDarkModeOn, "darkMode") } }
    var timerAlertsOn: Bool { didSet { save(timerAlertsOn, "timerAlerts") } }
    var language: String { didSet { save(language, "language") } }
    var region: String { didSet { save(region, "region") } }

    @ObservationIgnored private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        func load<T: Decodable>(_ key: String, _ fallback: T) -> T {
            guard let data = defaults.data(forKey: key),
                  let value = try? JSONDecoder().decode([T].self, from: data).first
            else { return fallback }
            return value
        }
        self.defaults = defaults
        favoriteIDs = load("favorites", [])
        ratings = load("ratings", [:])
        notes = load("notes", [])
        mealPlans = load("mealPlans", [])
        searchHistory = load("searchHistory", [])
        profile = load("profile", Profile())
        isDarkModeOn = load("darkMode", false)
        timerAlertsOn = load("timerAlerts", true)
        language = load("language", "English")
        region = load("region", "Malaysia")
    }

    /// Wrapped in an array so single values such as `true` encode as valid JSON everywhere.
    private func save<T: Encodable>(_ value: T, _ key: String) {
        defaults.set(try? JSONEncoder().encode([value]), forKey: key)
    }

    // MARK: Account

    var isLoggedIn: Bool { !profile.name.isEmpty }

    func logIn(name: String) {
        profile.name = name.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    /// Clears the profile. Favorites, notes and meal plans stay on the device.
    func logOut() {
        profile = Profile()
    }

    // MARK: Favorites and ratings

    func isFavorite(_ recipe: Recipe) -> Bool {
        favoriteIDs.contains(recipe.id)
    }

    func toggleFavorite(_ recipe: Recipe) {
        if isFavorite(recipe) {
            favoriteIDs.removeAll { $0 == recipe.id }
        } else {
            favoriteIDs.append(recipe.id)
        }
    }

    /// Removes a favorite and returns where it was, so it can be put back.
    @discardableResult
    func removeFavorite(_ recipe: Recipe) -> Int? {
        guard let index = favoriteIDs.firstIndex(of: recipe.id) else { return nil }
        favoriteIDs.remove(at: index)
        return index
    }

    /// Puts a removed favorite back where it was.
    func restoreFavorite(_ recipe: Recipe, at index: Int) {
        guard !isFavorite(recipe) else { return }
        favoriteIDs.insert(recipe.id, at: min(index, favoriteIDs.count))
    }

    func rate(_ recipe: Recipe, stars: Int) {
        ratings[recipe.id] = stars
    }

    // MARK: Notes and meal plans

    func addNote(_ text: String) {
        let text = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return }
        notes.insert(Note(text: text), at: 0)
    }

    func deleteNote(_ note: Note) {
        notes.removeAll { $0.id == note.id }
    }

    func addMealPlan(recipeID: String, date: Date) {
        mealPlans.append(MealPlan(recipeID: recipeID, date: date))
        mealPlans.sort { $0.date < $1.date }
    }

    /// The first planned meal that hasn't passed yet.
    func nextMealPlan(after date: Date) -> MealPlan? {
        mealPlans.first { $0.date >= date }
    }

    func deleteMealPlan(_ plan: MealPlan) {
        mealPlans.removeAll { $0.id == plan.id }
    }

    // MARK: Search history

    func addSearch(_ text: String) {
        let text = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return }
        let others = searchHistory.filter { $0.caseInsensitiveCompare(text) != .orderedSame }
        searchHistory = Array(([text] + others).prefix(10))
    }

    func clearSearchHistory() {
        searchHistory = []
    }
}

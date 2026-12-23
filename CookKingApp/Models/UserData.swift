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
    var date: Date
    /// Breakfast, lunch or dinner. Plans saved before this existed don't
    /// have one, so it is worked out from the time instead.
    var mealTime: MealTime?

    var meal: MealTime { mealTime ?? MealTime(date: date) }
}

struct Profile: Codable, Hashable {
    var name = ""
    var email = ""
    var phone = ""
    var bio = ""
    /// Background of the letter avatar, from `ProfilePicture.colors`.
    var avatarColor = 0
    var diets: Set<Diet> = []
    var spice: SpiceLevel = .medium
    /// How many people the user usually cooks for. Recipes open at this size.
    var servings: Int?
    var skill: CookingSkill = .homeCook

    init() {}

    /// Profiles saved before a field existed still load, with its default.
    init(from decoder: Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        let empty = Profile()
        name = try values.decodeIfPresent(String.self, forKey: .name) ?? empty.name
        email = try values.decodeIfPresent(String.self, forKey: .email) ?? empty.email
        phone = try values.decodeIfPresent(String.self, forKey: .phone) ?? empty.phone
        bio = try values.decodeIfPresent(String.self, forKey: .bio) ?? empty.bio
        avatarColor = try values.decodeIfPresent(Int.self, forKey: .avatarColor) ?? empty.avatarColor
        diets = (try? values.decodeIfPresent(Set<Diet>.self, forKey: .diets)) ?? empty.diets
        spice = (try? values.decodeIfPresent(SpiceLevel.self, forKey: .spice)) ?? empty.spice
        servings = try values.decodeIfPresent(Int.self, forKey: .servings)
        skill = (try? values.decodeIfPresent(CookingSkill.self, forKey: .skill)) ?? empty.skill
    }

    /// True when the dish suits the user's diet.
    func fits(_ recipe: Recipe) -> Bool {
        DietCheck.fits(recipe, diets)
    }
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
    /// Light, dark, or the same as the iPhone.
    var appearance: Appearance { didSet { save(appearance, "appearance") } }
    var timerAlertsOn: Bool { didSet { save(timerAlertsOn, "timerAlerts") } }
    /// Reminds the user to start cooking before each planned meal.
    var mealRemindersOn: Bool { didSet { save(mealRemindersOn, "mealReminders") } }
    /// Shopping list items ticked off, as "week|item" keys.
    private(set) var shoppingTicks: Set<String> { didSet { save(shoppingTicks, "shoppingTicks") } }
    var language: String { didSet { save(language, "language") } }
    var region: String { didSet { save(region, "region") } }

    /// The profile photo, as a small JPEG. Kept in a file, not in settings.
    private(set) var avatarData: Data?

    @ObservationIgnored private let defaults: UserDefaults
    @ObservationIgnored private let avatarFile: URL?

    init(defaults: UserDefaults = .standard,
         avatarFile: URL? = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)
            .first?.appendingPathComponent("avatar.jpg")) {
        self.avatarFile = avatarFile
        avatarData = avatarFile.flatMap { try? Data(contentsOf: $0) }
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
        // Before this setting, a Dark Mode switch forced light when off.
        // Its "on" is kept; "off" now follows the iPhone.
        appearance = load("appearance", load("darkMode", false) ? Appearance.dark : .system)
        timerAlertsOn = load("timerAlerts", true)
        mealRemindersOn = load("mealReminders", true)
        shoppingTicks = load("shoppingTicks", [])
        language = load("language", "English")
        region = load("region", "Malaysia")
    }

    /// Wrapped in an array so single values such as `true` encode as valid JSON everywhere.
    private func save<T: Encodable>(_ value: T, _ key: String) {
        defaults.set(try? JSONEncoder().encode([value]), forKey: key)
    }

    // MARK: Account

    var isLoggedIn: Bool { !profile.name.isEmpty }

    /// Saves a new profile photo, or removes it when `data` is nil.
    func setAvatar(_ data: Data?) {
        avatarData = data
        guard let avatarFile else { return }
        if let data {
            try? FileManager.default.createDirectory(at: avatarFile.deletingLastPathComponent(),
                                                     withIntermediateDirectories: true)
            try? data.write(to: avatarFile, options: .atomic)
        } else {
            try? FileManager.default.removeItem(at: avatarFile)
        }
    }

    func logIn(name: String) {
        profile.name = name.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    /// Clears the profile. Favorites, notes and meal plans stay on the device.
    func logOut() {
        profile = Profile()
        setAvatar(nil)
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

    // MARK: Shopping list

    func isTicked(_ key: String) -> Bool { shoppingTicks.contains(key) }

    func toggleTick(_ key: String) {
        if shoppingTicks.contains(key) { shoppingTicks.remove(key) } else { shoppingTicks.insert(key) }
    }

    /// Unticks every item on one week's list.
    func clearTicks(week: String) {
        shoppingTicks = shoppingTicks.filter { !$0.hasPrefix(week + "|") }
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

    @discardableResult
    func addMealPlan(recipeID: String, date: Date, meal: MealTime? = nil) -> MealPlan {
        let plan = MealPlan(recipeID: recipeID, date: date, mealTime: meal)
        mealPlans.append(plan)
        mealPlans.sort { $0.date < $1.date }
        return plan
    }

    /// Saves a changed time, day or meal.
    func updateMealPlan(_ plan: MealPlan) {
        guard let index = mealPlans.firstIndex(where: { $0.id == plan.id }) else { return }
        mealPlans[index] = plan
        mealPlans.sort { $0.date < $1.date }
    }

    /// Puts back a plan that was just removed.
    func restoreMealPlan(_ plan: MealPlan) {
        guard !mealPlans.contains(where: { $0.id == plan.id }) else { return }
        mealPlans.append(plan)
        mealPlans.sort { $0.date < $1.date }
    }

    /// Plans on one day, earliest first.
    func mealPlans(on day: Date, calendar: Calendar = .current) -> [MealPlan] {
        mealPlans.filter { calendar.isDate($0.date, inSameDayAs: day) }
    }

    /// Plans from `start` up to, but not including, `end`.
    func mealPlans(from start: Date, to end: Date) -> [MealPlan] {
        mealPlans.filter { $0.date >= start && $0.date < end }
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

    func removeSearch(_ text: String) {
        searchHistory.removeAll { $0 == text }
    }

    func clearSearchHistory() {
        searchHistory = []
    }
}

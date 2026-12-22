import Foundation
import Observation

/// Cook King's own recipes, loaded from `recipes.json` (to add a dish, add it
/// there), plus any TheMealDB recipes the user has opened.
@Observable
final class RecipeLibrary {
    /// Cook King's own recipes. Lists and search use only these.
    let recipes: [Recipe]

    /// Online recipes the user has opened, kept so favorites and meal plans
    /// still show them later, even without internet.
    private(set) var downloaded: [String: Recipe] = [:]
    @ObservationIgnored private var downloadsFile: URL?

    init(bundle: Bundle = .main) {
        let folder = URL.applicationSupportDirectory
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let file = folder.appending(path: "mealdb-recipes.json")
        downloadsFile = file
        if let data = try? Data(contentsOf: file),
           let saved = try? JSONDecoder().decode([Recipe].self, from: data) {
            downloaded = Dictionary(saved.map { ($0.id, $0) }, uniquingKeysWith: { $1 })
        }

        guard let url = bundle.url(forResource: "recipes", withExtension: "json") else {
            assertionFailure("recipes.json is missing from the app")
            recipes = []
            return
        }
        do {
            recipes = try JSONDecoder().decode([Recipe].self, from: Data(contentsOf: url))
        } catch {
            assertionFailure("recipes.json could not be read: \(error)")
            recipes = []
        }
    }

    init(recipes: [Recipe]) {
        self.recipes = recipes
    }

    var cuisines: [String] {
        Set(recipes.flatMap(\.cuisines)).sorted()
    }

    func recipe(id: String) -> Recipe? {
        recipes.first { $0.id == id } ?? downloaded[id]
    }

    /// Downloads a TheMealDB recipe, or returns the saved copy.
    @MainActor
    func loadMealDB(id: String) async throws -> Recipe {
        if let saved = downloaded[id] { return saved }
        let recipe = try await MealDB.recipe(id: id)
        downloaded[id] = recipe
        if let downloadsFile {
            try? JSONEncoder().encode(Array(downloaded.values)).write(to: downloadsFile, options: .atomic)
        }
        return recipe
    }

    /// Keeps the order of `ids`.
    func recipes(ids: [String]) -> [Recipe] {
        ids.compactMap(recipe(id:))
    }

    func recipes(for meal: MealTime) -> [Recipe] {
        recipes.filter { $0.meals.contains(meal) }
    }

    func search(_ query: String, cuisine: String?) -> [Recipe] {
        recipes.filter { recipe in
            recipe.matches(query) && (cuisine.map(recipe.cuisines.contains) ?? true)
        }
    }
}

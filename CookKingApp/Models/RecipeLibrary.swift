import Foundation
import Observation

/// Loads every recipe from `recipes.json`. To add a dish, add it there.
@Observable
final class RecipeLibrary {
    let recipes: [Recipe]

    init(bundle: Bundle = .main) {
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
        recipes.first { $0.id == id }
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

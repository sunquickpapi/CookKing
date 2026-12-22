import Observation

/// Every page that can be pushed on top of a tab.
enum Route: Hashable {
    case recipe(id: String)
    case cook(recipeID: String, servingIndex: Int)
    case meal(recipeID: String)
    case timer(label: String)
    case recommended
    /// TheMealDB dishes, optionally starting with a search.
    case explore(query: String?)
    case myList
    /// Opens with a recipe already chosen when `recipeID` is set.
    case mealPlanner(recipeID: String?)
    case editProfile
    case plans
    case about
    case feedback
    case languageRegion
    case help
}

enum AppTab: Hashable {
    case home, search, favorites, profile
}

@Observable
final class AppRouter {
    var tab: AppTab = .home
    var homePath: [Route] = []
    var searchPath: [Route] = []
    var favoritesPath: [Route] = []
    var profilePath: [Route] = []

    /// Clears every page and returns to the home screen.
    func goHome() {
        homePath = []
        searchPath = []
        favoritesPath = []
        profilePath = []
        tab = .home
    }
}

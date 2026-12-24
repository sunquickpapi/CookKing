import Foundation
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
    /// Ingredients for the meals planned in the week starting on this day.
    case shoppingList(week: Date)
    case editProfile
    case plans
    case about
    case feedback
    case languageRegion
    case help
}

enum AppTab: Hashable {
    case home, planner, favorites, profile, search
}

@Observable
final class AppRouter {
    var tab: AppTab = .home
    var homePath: [Route] = []
    var plannerPath: [Route] = []
    var searchPath: [Route] = []
    var favoritesPath: [Route] = []
    var profilePath: [Route] = []
    /// The words in the Search tab. Kept here so the tab bar's search field
    /// on iOS 26 and the Search page share them.
    var searchText = ""

    /// Opens a page on top of the current tab.
    func push(_ route: Route) {
        switch tab {
        case .home: homePath.append(route)
        case .planner: plannerPath.append(route)
        case .search: searchPath.append(route)
        case .favorites: favoritesPath.append(route)
        case .profile: profilePath.append(route)
        }
    }

    /// Clears every page and returns to the home screen.
    func goHome() {
        homePath = []
        plannerPath = []
        searchPath = []
        favoritesPath = []
        profilePath = []
        tab = .home
    }
}

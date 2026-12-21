import Observation

/// Every page that can be pushed on top of a tab.
enum Route: Hashable {
    case recipe(id: String)
    case cook(recipeID: String, servingIndex: Int)
    case meal(recipeID: String)
    case timer(label: String)
    case recommended
    case myList
    case mealPlanner
    case settings
    case profile
    case about
    case feedback
    case languageRegion
    case help
}

enum AppTab: Hashable {
    case home, search, favorites
}

@Observable
final class AppRouter {
    var tab: AppTab = .home
    var homePath: [Route] = []
    var searchPath: [Route] = []
    var favoritesPath: [Route] = []

    /// Opens a page on whichever tab is showing.
    func open(_ route: Route) {
        switch tab {
        case .home: homePath.append(route)
        case .search: searchPath.append(route)
        case .favorites: favoritesPath.append(route)
        }
    }

    /// Clears every page and returns to the home screen.
    func goHome() {
        homePath = []
        searchPath = []
        favoritesPath = []
        tab = .home
    }
}

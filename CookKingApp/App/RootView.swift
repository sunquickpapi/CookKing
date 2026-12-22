import SwiftUI

/// Splash, then login (first launch only), then the main tabs.
struct RootView: View {
    @Environment(UserData.self) private var userData
    @State private var showSplash = true

    var body: some View {
        Group {
            if showSplash {
                WelcomeView()
            } else if userData.isLoggedIn {
                MainTabView()
            } else {
                LoginView()
            }
        }
        .preferredColorScheme(userData.isDarkModeOn ? .dark : .light)
        .task {
            try? await Task.sleep(for: WelcomeView.duration)
            withAnimation { showSplash = false }
        }
    }
}

struct MainTabView: View {
    @Environment(AppRouter.self) private var router
    @Environment(CookingTimer.self) private var timer
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        @Bindable var router = router
        @Bindable var timer = timer

        TabView(selection: $router.tab) {
            NavigationStack(path: $router.homePath) {
                HomeView().withRoutes()
            }
            .tabItem { Label("Home", systemImage: "house.circle") }
            .tag(AppTab.home)

            NavigationStack(path: $router.searchPath) {
                SearchView().withRoutes()
            }
            .tabItem { Label("Search", systemImage: "magnifyingglass.circle") }
            .tag(AppTab.search)

            NavigationStack(path: $router.favoritesPath) {
                FavoritesView().withRoutes()
            }
            .tabItem { Label("Favorites", systemImage: "heart.circle") }
            .tag(AppTab.favorites)

            NavigationStack(path: $router.profilePath) {
                ProfileView().withRoutes()
            }
            .tabItem { Label("Profile", systemImage: "person.circle") }
            .tag(AppTab.profile)
        }
        .tint(.orange)
        .alert("Time's Up!", isPresented: $timer.didFinish) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("Your Cook King timer has finished.")
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { timer.refresh() }
        }
    }
}

private extension View {
    /// Maps each `Route` to its screen.
    func withRoutes() -> some View {
        navigationDestination(for: Route.self) { route in
            RouteView(route: route)
        }
    }
}

private struct RouteView: View {
    let route: Route
    @Environment(RecipeLibrary.self) private var library

    var body: some View {
        switch route {
        case .recipe(let id):
            if let recipe = library.recipe(id: id) {
                RecipeDetailView(recipe: recipe)
            } else if id.hasPrefix(MealDB.idPrefix) {
                MealDBRecipeView(id: id)
            }
        case .cook(let id, let index):
            if let recipe = library.recipe(id: id), recipe.servings.indices.contains(index) {
                CookView(recipe: recipe, serving: recipe.servings[index])
            }
        case .meal(let id):
            if let recipe = library.recipe(id: id) {
                FinishedMealView(recipe: recipe)
            }
        case .timer(let label): TimerView(label: label)
        case .recommended: RecommendedView()
        case .explore(let query): ExploreView(query: query ?? "")
        case .myList: MyListView()
        case .mealPlanner(let id):
            MealPlannerView(recipe: id.flatMap(library.recipe(id:)))
        case .editProfile: EditProfileView()
        case .plans: PlansView()
        case .about: AboutView()
        case .feedback: FeedbackView()
        case .languageRegion: LanguageRegionView()
        case .help: HelpSupportView()
        }
    }
}

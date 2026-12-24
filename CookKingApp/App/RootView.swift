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
        .onAppear { applyAppearance(animated: false) }
        .onChange(of: userData.appearance) { applyAppearance(animated: true) }
        .task {
            try? await Task.sleep(for: WelcomeView.duration)
            withAnimation { showSplash = false }
        }
    }

    /// Sets light or dark on the whole window, sheets and alerts included.
    /// Done on the window because SwiftUI doesn't always switch back to
    /// following the iPhone after being told light or dark.
    private func applyAppearance(animated: Bool) {
        let style: UIUserInterfaceStyle = switch userData.appearance {
        case .system: .unspecified
        case .light: .light
        case .dark: .dark
        }
        for case let scene as UIWindowScene in UIApplication.shared.connectedScenes {
            for window in scene.windows where window.overrideUserInterfaceStyle != style {
                if animated {
                    UIView.transition(with: window, duration: 0.3, options: .transitionCrossDissolve) {
                        window.overrideUserInterfaceStyle = style
                    }
                } else {
                    window.overrideUserInterfaceStyle = style
                }
            }
        }
    }
}

struct MainTabView: View {
    @Environment(AppRouter.self) private var router
    @Environment(CookingTimer.self) private var timer
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        @Bindable var timer = timer

        tabs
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

extension MainTabView {
    /// Plain outline icons; iOS fills in the selected one.
    @ViewBuilder
    var tabs: some View {
        @Bindable var router = router
        if #available(iOS 18, *) {
            // The search tab gets its own glass button on iOS 26 and later,
            // like Apple's own apps.
            TabView(selection: $router.tab) {
                Tab("Home", systemImage: "house", value: AppTab.home) {
                    NavigationStack(path: $router.homePath) { HomeView().withRoutes() }
                }
                Tab("Planner", systemImage: "calendar", value: AppTab.planner) {
                    NavigationStack(path: $router.plannerPath) { MealPlannerView(isTab: true).withRoutes() }
                }
                Tab("Favorites", systemImage: "heart", value: AppTab.favorites) {
                    NavigationStack(path: $router.favoritesPath) { FavoritesView().withRoutes() }
                }
                Tab("Profile", systemImage: "person", value: AppTab.profile) {
                    NavigationStack(path: $router.profilePath) { ProfileView().withRoutes() }
                }
                Tab(value: AppTab.search, role: .search) {
                    NavigationStack(path: $router.searchPath) { SearchView().withRoutes() }
                        .modifier(TabBarSearchField(text: $router.searchText))
                }
            }
        } else {
            TabView(selection: $router.tab) {
                NavigationStack(path: $router.homePath) { HomeView().withRoutes() }
                    .tabItem { Label("Home", systemImage: "house") }
                    .tag(AppTab.home)
                // Same order as iOS 18 and later, with Search last.
                NavigationStack(path: $router.plannerPath) { MealPlannerView(isTab: true).withRoutes() }
                    .tabItem { Label("Planner", systemImage: "calendar") }
                    .tag(AppTab.planner)
                NavigationStack(path: $router.favoritesPath) { FavoritesView().withRoutes() }
                    .tabItem { Label("Favorites", systemImage: "heart") }
                    .tag(AppTab.favorites)
                NavigationStack(path: $router.profilePath) { ProfileView().withRoutes() }
                    .tabItem { Label("Profile", systemImage: "person") }
                    .tag(AppTab.profile)
                NavigationStack(path: $router.searchPath) { SearchView().withRoutes() }
                    .tabItem { Label("Search", systemImage: "magnifyingglass") }
                    .tag(AppTab.search)
            }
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
        case .shoppingList(let week): ShoppingListView(week: PlannerWeek(containing: week))
        case .editProfile: EditProfileView()
        case .plans: PlansView()
        case .about: AboutView()
        case .feedback: FeedbackView()
        case .languageRegion: LanguageRegionView()
        case .help: HelpSupportView()
        }
    }
}

/// On iOS 26 and later, a search tab with a search field gets its own round
/// glass button at the end of the tab bar, and the field opens at the bottom.
/// Older iOS keeps the field on the Search page instead.
private struct TabBarSearchField: ViewModifier {
    @Binding var text: String

    func body(content: Content) -> some View {
        if #available(iOS 26, *) {
            content.searchable(text: $text, prompt: "Dishes, cuisines or ingredients")
        } else {
            content
        }
    }
}

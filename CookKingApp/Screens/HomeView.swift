import SwiftUI

struct HomeView: View {
    @Environment(RecipeLibrary.self) private var library
    @Environment(AppRouter.self) private var router
    @State private var isSidebarVisible = false

    // Change these lists to choose what appears on Home.
    private let featured = ["spaghetti-aglio-olio", "spaghetti-bolognese", "spaghetti-meatballs"]
    private let dinner = ["penang-laksa", "tom-yum", "chicken-shawarma"]
    private let more = ["beef-stick-garlic", "fried-noodles", "crispy-fried-chicken",
                        "char-kuey-teow", "grilled-salmon", "chili-crab"]

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                Text("Featured Dishes").fontWeight(.heavy)
                TabView {
                    ForEach(library.recipes(ids: featured)) { FeaturedDishCard(recipe: $0) }
                }
                .tabViewStyle(.page)
                .indexViewStyle(.page(backgroundDisplayMode: .always))
                .frame(height: 230)

                HStack {
                    Text("Recommended for Dinner").fontWeight(.heavy)
                    Spacer()
                    NavigationLink("Show All", value: Route.recommended)
                        .fontWeight(.heavy)
                }
                .padding(.horizontal)

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 20) {
                        ForEach(library.recipes(ids: dinner)) { RecipeCard(recipe: $0) }
                    }
                    .padding(.horizontal)
                    .padding(.vertical, 5)
                }

                VStack(spacing: 15) {
                    ForEach(library.recipes(ids: more)) { RecipeRow(recipe: $0) }
                }
                .padding(.horizontal)
            }
            .padding(.vertical)
        }
        .cookKingPage()
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                Button("Menu", systemImage: "line.horizontal.3") {
                    withAnimation { isSidebarVisible = true }
                }
            }
            ToolbarItem(placement: .topBarTrailing) {
                Button("Search", systemImage: "magnifyingglass") { router.tab = .search }
            }
        }
        .toolbar(isSidebarVisible ? .hidden : .visible, for: .navigationBar, .tabBar)
        .overlay {
            if isSidebarVisible { SidebarView(isVisible: $isSidebarVisible) }
        }
    }
}

struct RecommendedView: View {
    @Environment(RecipeLibrary.self) private var library
    private let columns = [GridItem(.adaptive(minimum: 160), spacing: 15)]

    var body: some View {
        ScrollView {
            Text("Recommended for Dinner").font(.title2.bold())
            LazyVGrid(columns: columns, spacing: 20) {
                ForEach(library.recipes) { RecipeCard(recipe: $0) }
            }
            .padding()
        }
        .cookKingPage()
    }
}

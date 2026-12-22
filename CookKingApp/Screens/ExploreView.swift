import SwiftUI

/// Dishes from around the world, from TheMealDB.
struct ExploreView: View {
    @State private var query: String
    @State private var cuisine = "Malaysian"
    @State private var cuisines: [String] = []
    @State private var dishes: [MealSummary] = []
    @State private var isLoading = true
    @State private var failed = false
    /// Changing this downloads the list again.
    @State private var attempt = 0

    private let columns = [GridItem(.adaptive(minimum: 160), spacing: 12)]

    init(query: String = "") {
        _query = State(initialValue: query)
    }

    private var isSearching: Bool {
        !query.trimmingCharacters(in: .whitespaces).isEmpty
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                searchBar
                if !isSearching && !cuisines.isEmpty { cuisineChips }
                Text(isSearching ? "Results" : "\(cuisine) Dishes")
                    .font(.title3.bold())
                    .accessibilityAddTraits(.isHeader)
                content
                Text("Recipes and photos from TheMealDB.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity)
            }
            .padding()
        }
        .scrollDismissesKeyboard(.immediately)
        .cookKingPage()
        .task {
            if cuisines.isEmpty { cuisines = (try? await MealDB.cuisines()) ?? [] }
        }
        // Runs again whenever the search, cuisine or retry changes.
        .task(id: "\(query)|\(cuisine)|\(attempt)") { await load() }
    }

    @ViewBuilder
    private var content: some View {
        if isLoading && dishes.isEmpty {
            ProgressView().frame(maxWidth: .infinity, minHeight: 200)
        } else if failed {
            VStack(spacing: 12) {
                Image(systemName: "wifi.exclamationmark").font(.largeTitle)
                Text("Can't reach TheMealDB. Check your internet connection.")
                    .multilineTextAlignment(.center)
                Button("Try Again") { attempt += 1 }
                    .buttonStyle(PrimaryButtonStyle())
                    .frame(maxWidth: 200)
            }
            .foregroundStyle(.secondary)
            .frame(maxWidth: .infinity, minHeight: 200)
        } else if dishes.isEmpty {
            Text("No dishes found")
                .font(.headline)
                .foregroundStyle(.secondary)
                .frame(maxWidth: .infinity, minHeight: 200)
        } else {
            LazyVGrid(columns: columns, spacing: 12) {
                ForEach(dishes) { ExploreCard(dish: $0) }
            }
        }
    }

    private var searchBar: some View {
        HStack {
            Image(systemName: "magnifyingglass").foregroundStyle(.secondary)
            TextField("Search dishes from around the world", text: $query)
                .submitLabel(.search)
                .autocorrectionDisabled()
            if isSearching {
                Button("Clear", systemImage: "xmark.circle.fill") { query = "" }
                    .labelStyle(.iconOnly)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(12)
        .cardStyle(cornerRadius: 10)
    }

    private var cuisineChips: some View {
        ScrollViewReader { reader in
            ScrollView(.horizontal, showsIndicators: false) {
                HStack {
                    ForEach(cuisines, id: \.self) { name in
                        let isSelected = cuisine == name
                        Button(name) { cuisine = name }
                            .font(.subheadline.weight(.semibold))
                            .padding(.horizontal, 14)
                            .padding(.vertical, 8)
                            .foregroundStyle(isSelected ? Color.white : Color.primary)
                            .background(isSelected ? Color.orange : Color.card)
                            .clipShape(Capsule())
                            .accessibilityAddTraits(isSelected ? .isSelected : [])
                            .id(name)
                    }
                }
            }
            // Starts with the chosen cuisine in view, not at "Afghan".
            .onAppear { reader.scrollTo(cuisine, anchor: .center) }
        }
    }

    private func load() async {
        let search = query.trimmingCharacters(in: .whitespaces)
        if !search.isEmpty {
            // Waits for a pause in typing before searching.
            try? await Task.sleep(for: .milliseconds(400))
            if Task.isCancelled { return }
        }
        isLoading = true
        failed = false
        do {
            let found = search.isEmpty
                ? try await MealDB.dishes(cuisine: cuisine)
                : try await MealDB.search(search)
            if Task.isCancelled { return }
            dishes = found
        } catch {
            if Task.isCancelled { return }
            dishes = []
            failed = true
        }
        isLoading = false
    }
}

private struct ExploreCard: View {
    let dish: MealSummary

    var body: some View {
        NavigationLink(value: Route.recipe(id: dish.id)) {
            VStack(alignment: .leading, spacing: 0) {
                Color.clear
                    .frame(width: 160, height: 115)
                    .overlay {
                        AsyncImage(url: dish.imageURL) { image in
                            image.resizable().scaledToFill()
                        } placeholder: {
                            Color.gray.opacity(0.15)
                        }
                    }
                    .clipped()
                    .accessibilityHidden(true)
                Text(dish.name)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Color.primary)
                    .lineLimit(2, reservesSpace: true)
                    .multilineTextAlignment(.leading)
                    .padding(12)
            }
            .frame(width: 160, alignment: .leading)
            .cardStyle()
        }
        .buttonStyle(.plain)
    }
}

/// Downloads a TheMealDB recipe, then shows it like any other recipe.
struct MealDBRecipeView: View {
    let id: String
    @Environment(RecipeLibrary.self) private var library
    @State private var recipe: Recipe?
    @State private var failed = false
    @State private var attempt = 0

    var body: some View {
        Group {
            if let recipe {
                RecipeDetailView(recipe: recipe)
            } else if failed {
                VStack(spacing: 12) {
                    Image(systemName: "wifi.exclamationmark").font(.largeTitle)
                    Text("This recipe needs the internet the first time you open it.")
                        .multilineTextAlignment(.center)
                    Button("Try Again") { attempt += 1 }
                        .buttonStyle(PrimaryButtonStyle())
                        .frame(maxWidth: 200)
                }
                .foregroundStyle(.secondary)
                .padding()
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .cookKingPage()
            } else {
                ProgressView()
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .cookKingPage()
            }
        }
        .task(id: attempt) {
            failed = false
            do {
                recipe = try await library.loadMealDB(id: id)
            } catch {
                failed = true
            }
        }
    }
}

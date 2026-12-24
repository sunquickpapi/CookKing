import SwiftUI

/// Finds Cook King recipes by name, cuisine or ingredient, with ideas to
/// browse before typing and TheMealDB dishes below the results.
struct SearchView: View {
    @Environment(RecipeLibrary.self) private var library
    @Environment(UserData.self) private var userData
    @Environment(AppRouter.self) private var router
    /// The typed words, shared with the tab bar's search field on iOS 26.
    private var query: String {
        get { router.searchText }
        nonmutating set { router.searchText = newValue }
    }
    private var queryBinding: Binding<String> {
        Binding(get: { router.searchText }, set: { router.searchText = $0 })
    }
    /// iOS 26 and later use the search field in the tab bar.
    private var usesTabBarField: Bool {
        if #available(iOS 26, *) { return true }
        return false
    }
    @State private var filters = SearchFilters()
    @State private var showsFilters = false
    /// Shows dishes the profile's diet would hide, until the page is left.
    @State private var ignoresDiet = false
    @FocusState private var isTyping: Bool

    /// TheMealDB dishes for the current words.
    @State private var worldDishes: [MealSummary] = []
    @State private var worldState = WorldState.idle

    private enum WorldState { case idle, loading, done, failed }

    /// The recipes to search: all of them, or those that suit the diet.
    private var pool: [Recipe] {
        ignoresDiet ? library.recipes : library.recipes.filter(userData.profile.fits)
    }

    private var hiddenByDiet: Int { library.recipes.count - pool.count }

    private var trimmed: String { query.trimmingCharacters(in: .whitespacesAndNewlines) }
    private var isBrowsing: Bool { trimmed.isEmpty && !filters.isActive }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                LargeHeader(eyebrow: "Discover") {
                    Text("Search")
                } buttons: {
                    filterButton
                }

                VStack(alignment: .leading, spacing: 12) {
                    if !usesTabBarField { searchField }
                    if filters.isActive || filters.sort != .relevance { activeFilters }
                }
                .padding(.horizontal)

                if isBrowsing {
                    browse
                } else {
                    results
                }
            }
            .padding(.bottom, 40)
        }
        .scrollDismissesKeyboard(.immediately)
        .onSubmit(of: .search) { userData.addSearch(trimmed) }
        .collapsingHeader { filterButton }
        .sheet(isPresented: $showsFilters) {
            SearchFilterSheet(filters: $filters, cuisines: library.cuisines, recipes: pool, query: trimmed)
        }
        .task(id: trimmed) { await loadWorldDishes() }
        .animation(.snappy, value: isBrowsing)
        .animation(.snappy, value: filters)
        .onChange(of: router.searchPath.count) { old, new in
            // Remembers the words when a result is opened.
            if new > old, !trimmed.isEmpty { userData.addSearch(trimmed) }
        }
    }

    // MARK: Top

    private var filterButton: some View {
        Button { showsFilters = true } label: {
            HeaderIcon(systemName: "slider.horizontal.3")
                .overlay(alignment: .topTrailing) {
                    if filters.count > 0 {
                        Text("\(filters.count)")
                            .font(.caption2.bold())
                            .foregroundStyle(.white)
                            .frame(width: 18, height: 18)
                            .background(Color.orange, in: Circle())
                            .offset(x: 4, y: -4)
                    }
                }
        }
        .buttonStyle(.plain)
        .accessibilityLabel(filters.count > 0 ? "Filters, \(filters.count) on" : "Filters")
    }

    private var searchField: some View {
        HStack(spacing: 10) {
            HStack(spacing: 8) {
                Image(systemName: "magnifyingglass")
                    .foregroundStyle(.secondary)
                TextField("Dishes, cuisines or ingredients", text: queryBinding)
                    .focused($isTyping)
                    .submitLabel(.search)
                    .autocorrectionDisabled()
                    .onSubmit { userData.addSearch(trimmed) }
                if !query.isEmpty {
                    Button("Clear", systemImage: "xmark.circle.fill") { query = "" }
                        .labelStyle(.iconOnly)
                        .foregroundStyle(.secondary)
                }
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 12)
            .background(Color.card, in: RoundedRectangle(cornerRadius: 14))
            .overlay {
                RoundedRectangle(cornerRadius: 14)
                    .strokeBorder(Color.orange.opacity(isTyping ? 0.6 : 0), lineWidth: 1.5)
            }
            .shadow(color: .black.opacity(0.06), radius: 4, y: 2)

            if isTyping {
                Button("Cancel") {
                    query = ""
                    isTyping = false
                }
                .foregroundStyle(.orange)
                .transition(.move(edge: .trailing).combined(with: .opacity))
            }
        }
        .animation(.snappy, value: isTyping)
    }

    /// The filters that are on, each with a cross to turn it off.
    private var activeFilters: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                if let cuisine = filters.cuisine {
                    chip(cuisine, icon: "fork.knife") { filters.cuisine = nil }
                }
                if let meal = filters.meal {
                    chip(meal.title, icon: meal.icon) { filters.meal = nil }
                }
                if let most = filters.maxMinutes {
                    chip("Under \(most) min", icon: "clock") { filters.maxMinutes = nil }
                }
                if filters.sort != .relevance {
                    chip(filters.sort.rawValue, icon: "arrow.up.arrow.down") { filters.sort = .relevance }
                }
                if filters.count > 1 {
                    Button("Clear All") { filters = SearchFilters() }
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.secondary)
                        .padding(.horizontal, 6)
                }
            }
        }
    }

    private func chip(_ title: String, icon: String, remove: @escaping () -> Void) -> some View {
        Button(action: remove) {
            HStack(spacing: 6) {
                Image(systemName: icon).font(.caption)
                Text(title)
                Image(systemName: "xmark").font(.caption2.bold())
            }
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(.white)
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(Color.orange.gradient, in: Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Remove filter \(title)")
    }

    // MARK: Before typing

    @ViewBuilder
    private var browse: some View {
        if !userData.searchHistory.isEmpty {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    SectionHeading("Recent Searches")
                    Spacer()
                    Button("Clear") { withAnimation(.snappy) { userData.clearSearchHistory() } }
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.orange)
                }
                .padding(.horizontal)
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(userData.searchHistory, id: \.self) { text in
                            HStack(spacing: 8) {
                                Button {
                                    query = text
                                } label: {
                                    Label(text, systemImage: "clock.arrow.circlepath")
                                        .font(.subheadline)
                                }
                                .buttonStyle(.plain)
                                Button("Remove \(text)", systemImage: "xmark") {
                                    withAnimation(.snappy) { userData.removeSearch(text) }
                                }
                                .labelStyle(.iconOnly)
                                .font(.caption2.bold())
                                .foregroundStyle(.secondary)
                            }
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
                            .background(Color.card, in: Capsule())
                        }
                    }
                    .padding(.horizontal)
                }
            }
        }

        quickIdeas
        cuisineGrid
        tryNew

        ExploreBanner().padding(.horizontal)
    }

    private struct Idea: Identifiable {
        let title: String
        let icon: String
        let color: Color
        let filters: SearchFilters
        var id: String { title }
    }

    private var ideas: [Idea] {
        var list = [
            Idea(title: "Under 20 min", icon: "bolt.fill", color: .orange,
                 filters: SearchFilters(maxMinutes: 20)),
            Idea(title: "Breakfast", icon: MealTime.breakfast.icon, color: .pink,
                 filters: SearchFilters(meal: .breakfast)),
            Idea(title: "Dinner", icon: MealTime.dinner.icon, color: .indigo,
                 filters: SearchFilters(meal: .dinner)),
        ]
        if library.cuisines.contains("Healthy") {
            list.append(Idea(title: "Healthy", icon: "leaf.fill", color: .green,
                             filters: SearchFilters(cuisine: "Healthy")))
        }
        return list.filter { idea in pool.contains { RecipeSearch.passes($0, idea.filters) } }
    }

    private var quickIdeas: some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionHeading("Quick Ideas").padding(.horizontal)
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)],
                      spacing: 12) {
                ForEach(ideas) { idea in
                    let count = pool.filter { RecipeSearch.passes($0, idea.filters) }.count
                    Button {
                        filters = idea.filters
                    } label: {
                        VStack(alignment: .leading, spacing: 10) {
                            Image(systemName: idea.icon)
                                .font(.title3)
                                .foregroundStyle(.white)
                            Spacer(minLength: 0)
                            VStack(alignment: .leading, spacing: 1) {
                                Text(idea.title).font(.headline)
                                Text("\(count) recipes")
                                    .font(.caption)
                                    .opacity(0.85)
                            }
                            .foregroundStyle(.white)
                        }
                        .frame(maxWidth: .infinity, minHeight: 92, alignment: .leading)
                        .padding(14)
                        .background(idea.color.gradient, in: RoundedRectangle(cornerRadius: 20))
                        .shadow(color: idea.color.opacity(0.3), radius: 6, y: 3)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal)
        }
    }

    private var cuisineGrid: some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionHeading("Browse by Cuisine").padding(.horizontal)
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)],
                      spacing: 12) {
                ForEach(library.cuisines.filter { cuisine in pool.contains { $0.cuisines.contains(cuisine) } },
                        id: \.self) { cuisine in
                    let dishes = pool.filter { $0.cuisines.contains(cuisine) }
                    Button {
                        filters = SearchFilters(cuisine: cuisine)
                    } label: {
                        ZStack(alignment: .bottomLeading) {
                            Color.gray.opacity(0.2)
                                .overlay {
                                    if let cover = dishes.first {
                                        RecipeImage(recipe: cover, contentMode: .fill)
                                    }
                                }
                                .clipped()
                            LinearGradient(colors: [.clear, .black.opacity(0.7)],
                                           startPoint: .center, endPoint: .bottom)
                            VStack(alignment: .leading, spacing: 1) {
                                Text(cuisine).font(.headline)
                                Text(dishes.count == 1 ? "1 recipe" : "\(dishes.count) recipes")
                                    .font(.caption)
                                    .opacity(0.85)
                            }
                            .foregroundStyle(.white)
                            .padding(12)
                        }
                        .frame(height: 110)
                        .clipShape(RoundedRectangle(cornerRadius: 20))
                        .contentShape(RoundedRectangle(cornerRadius: 20))
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("\(cuisine), \(dishes.count) recipes")
                }
            }
            .padding(.horizontal)
        }
    }

    /// Dishes that aren't favourites yet, changing each day.
    private var tryNew: some View {
        let others = pool.filter { !userData.isFavorite($0) }
        let fresh = others.isEmpty ? pool : others
        let day = Calendar.current.ordinality(of: .day, in: .era, for: Date()) ?? 0
        let picks = fresh.isEmpty ? [] : (0..<min(6, fresh.count)).map { fresh[(day * 7 + $0 * 5) % fresh.count] }
        let unique = picks.reduce(into: [Recipe]()) { list, recipe in
            if !list.contains(where: { $0.id == recipe.id }) { list.append(recipe) }
        }

        return VStack(alignment: .leading, spacing: 10) {
            SectionHeading("Try Something New").padding(.horizontal)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 12) {
                    ForEach(unique) { recipe in
                        NavigationLink(value: Route.recipe(id: recipe.id)) {
                            VStack(alignment: .leading, spacing: 6) {
                                RecipeImage(recipe: recipe, contentMode: .fill)
                                    .frame(width: 140, height: 140)
                                    .clipShape(RoundedRectangle(cornerRadius: 18))
                                Text(recipe.name)
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(Color.primary)
                                    .lineLimit(1)
                                Text(recipe.summary)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                    .lineLimit(1)
                            }
                            .frame(width: 140)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal)
            }
        }
    }

    // MARK: Results

    @ViewBuilder
    private var results: some View {
        let matches = RecipeSearch.results(in: pool, query: trimmed, filters: filters)
        let suggestions = RecipeSearch.suggestions(for: trimmed, in: library.recipes)
            .filter { $0 != trimmed.lowercased() }

        if !suggestions.isEmpty {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(suggestions, id: \.self) { word in
                        Button {
                            query = word
                            userData.addSearch(word)
                        } label: {
                            Label(word, systemImage: "magnifyingglass")
                                .font(.subheadline)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 7)
                                .background(Color.orange.opacity(0.12), in: Capsule())
                                .foregroundStyle(.orange)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal)
            }
        }

        if hiddenByDiet > 0 || ignoresDiet {
            HStack(spacing: 10) {
                Image(systemName: "leaf.fill").foregroundStyle(.green)
                Text(ignoresDiet ? "Showing dishes outside your diet"
                                 : "\(hiddenByDiet) hidden by your diet")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                Spacer(minLength: 8)
                Button(ignoresDiet ? "Hide Them" : "Show Anyway") {
                    withAnimation(.snappy) { ignoresDiet.toggle() }
                }
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.orange)
            }
            .padding(12)
            .background(Color.green.opacity(0.08), in: RoundedRectangle(cornerRadius: 14))
            .padding(.horizontal)
        }

        if matches.isEmpty {
            noResults
        } else {
            VStack(alignment: .leading, spacing: 12) {
                HStack(alignment: .firstTextBaseline) {
                    Text(matches.count == 1 ? "1 recipe" : "\(matches.count) recipes")
                        .font(.title3.bold())
                    Spacer()
                    Menu {
                        Picker("Sort", selection: $filters.sort) {
                            ForEach(SearchFilters.Sort.allCases) { Text($0.rawValue).tag($0) }
                        }
                    } label: {
                        Label(filters.sort.rawValue, systemImage: "arrow.up.arrow.down")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.orange)
                    }
                }
                VStack(spacing: 0) {
                    ForEach(Array(matches.enumerated()), id: \.element.id) { index, match in
                        if index > 0 { Divider().padding(.leading, 104) }
                        resultRow(match)
                    }
                }
                .cardStyle()
            }
            .padding(.horizontal)
        }

        if trimmed.count >= 3 { worldSection }
    }

    private func resultRow(_ match: SearchMatch) -> some View {
        let recipe = match.recipe
        return NavigationLink(value: Route.recipe(id: recipe.id)) {
            HStack(spacing: 12) {
                RecipeImage(recipe: recipe, contentMode: .fill)
                    .frame(width: 76, height: 76)
                    .clipShape(RoundedRectangle(cornerRadius: 14))
                VStack(alignment: .leading, spacing: 3) {
                    Text(highlighted(recipe.name))
                        .font(.headline)
                        .foregroundStyle(Color.primary)
                        .lineLimit(2)
                        .multilineTextAlignment(.leading)
                    Text(recipe.summary)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                    if let reason = match.reason {
                        Text(reason)
                            .font(.caption.weight(.medium))
                            .foregroundStyle(.orange)
                            .lineLimit(1)
                    }
                }
                Spacer(minLength: 0)
                FavoriteButton(recipe: recipe)
            }
            .padding(.leading, 14)
            .padding(.trailing, 4)
            .padding(.vertical, 10)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .contextMenu {
            if !recipe.servings.isEmpty {
                Button("Start Cooking", systemImage: "frying.pan") {
                    router.push(.cook(recipeID: recipe.id, servingIndex: 0))
                }
            }
            Button("Add to Meal Planner", systemImage: "calendar.badge.plus") {
                router.push(.mealPlanner(recipeID: recipe.id))
            }
            Button(userData.isFavorite(recipe) ? "Remove from Favorites" : "Add to Favorites",
                   systemImage: userData.isFavorite(recipe) ? "heart.slash" : "heart") {
                userData.toggleFavorite(recipe)
            }
        }
    }

    /// The name with the typed words in bold orange.
    private func highlighted(_ name: String) -> AttributedString {
        var text = AttributedString(name)
        for range in RecipeSearch.highlights(in: name, query: trimmed) {
            guard let lower = AttributedString.Index(range.lowerBound, within: text),
                  let upper = AttributedString.Index(range.upperBound, within: text) else { continue }
            text[lower..<upper].foregroundColor = .orange
            text[lower..<upper].inlinePresentationIntent = .stronglyEmphasized
        }
        return text
    }

    private var noResults: some View {
        VStack(spacing: 12) {
            Image(systemName: "fork.knife.circle")
                .font(.system(size: 54, weight: .light))
                .foregroundStyle(.orange)
            Text(trimmed.isEmpty ? "No recipes match these filters" : "No Cook King recipes for “\(trimmed)”")
                .font(.title3.bold())
                .multilineTextAlignment(.center)
            Text(filters.isActive
                 ? "Try removing a filter, or search dishes from around the world."
                 : "Check the spelling, or search dishes from around the world.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
            HStack(spacing: 10) {
                if filters.isActive {
                    Button("Clear Filters") { filters = SearchFilters() }
                        .buttonStyle(.bordered)
                }
                NavigationLink(value: Route.explore(query: trimmed.isEmpty ? nil : trimmed)) {
                    Text("Search the World")
                }
                .buttonStyle(.borderedProminent)
            }
            .tint(.orange)
            .padding(.top, 4)
        }
        .frame(maxWidth: .infinity)
        .padding(.horizontal, 32)
        .padding(.vertical, 24)
    }

    /// TheMealDB dishes for the same words, below Cook King's own.
    @ViewBuilder
    private var worldSection: some View {
        switch worldState {
        case .idle, .failed:
            EmptyView()
        case .loading:
            HStack(spacing: 10) {
                ProgressView()
                Text("Searching dishes from around the world…")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            .padding(.horizontal)
        case .done:
            if !worldDishes.isEmpty {
                VStack(alignment: .leading, spacing: 10) {
                    HStack(alignment: .firstTextBaseline) {
                        VStack(alignment: .leading, spacing: 2) {
                            SectionHeading("From Around the World")
                            Text("\(worldDishes.count) on TheMealDB")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        NavigationLink(value: Route.explore(query: trimmed)) {
                            Text("See All")
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(.orange)
                        }
                    }
                    .padding(.horizontal)
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 12) {
                            ForEach(worldDishes.prefix(10)) { dish in
                                NavigationLink(value: Route.recipe(id: dish.id)) {
                                    VStack(alignment: .leading, spacing: 6) {
                                        AsyncImage(url: dish.imageURL) { phase in
                                            if let image = phase.image {
                                                image.resizable().scaledToFill()
                                            } else {
                                                Color.gray.opacity(0.15)
                                            }
                                        }
                                        .frame(width: 130, height: 130)
                                        .clipShape(RoundedRectangle(cornerRadius: 18))
                                        Text(dish.name)
                                            .font(.subheadline.weight(.semibold))
                                            .foregroundStyle(Color.primary)
                                            .lineLimit(2)
                                            .multilineTextAlignment(.leading)
                                    }
                                    .frame(width: 130, alignment: .leading)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(.horizontal)
                    }
                }
            }
        }
    }

    private func loadWorldDishes() async {
        let words = trimmed
        guard words.count >= 3 else {
            worldDishes = []
            worldState = .idle
            return
        }
        // Waits for a pause in typing.
        try? await Task.sleep(for: .milliseconds(450))
        if Task.isCancelled { return }
        worldState = .loading
        do {
            let found = try await MealDB.search(words)
            if Task.isCancelled { return }
            worldDishes = found
            worldState = .done
        } catch {
            if Task.isCancelled { return }
            worldDishes = []
            worldState = .failed
        }
    }
}

/// A bold section title.
private struct SectionHeading: View {
    let title: String
    init(_ title: String) { self.title = title }

    var body: some View {
        Text(title)
            .font(.title3.bold())
            .accessibilityAddTraits(.isHeader)
    }
}

/// Cuisine, meal, time and order, with a live count.
private struct SearchFilterSheet: View {
    @Binding var filters: SearchFilters
    let cuisines: [String]
    let recipes: [Recipe]
    let query: String
    @State private var draft = SearchFilters()
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        let count = RecipeSearch.results(in: recipes, query: query, filters: draft).count

        NavigationStack {
            Form {
                Section("Cuisine") {
                    Picker("Cuisine", selection: $draft.cuisine) {
                        Text("Any").tag(String?.none)
                        ForEach(cuisines, id: \.self) { Text($0).tag(String?.some($0)) }
                    }
                }
                Section("Meal") {
                    Picker("Meal", selection: $draft.meal) {
                        Text("Any").tag(MealTime?.none)
                        ForEach(MealTime.allCases) { Text($0.title).tag(MealTime?.some($0)) }
                    }
                    .pickerStyle(.segmented)
                }
                Section("Cooking Time") {
                    Picker("Cooking time", selection: $draft.maxMinutes) {
                        Text("Any").tag(Int?.none)
                        ForEach(SearchFilters.timeChoices, id: \.self) { Text("≤\($0)m").tag(Int?.some($0)) }
                    }
                    .pickerStyle(.segmented)
                }
                Section("Sort By") {
                    Picker("Sort by", selection: $draft.sort) {
                        ForEach(SearchFilters.Sort.allCases) { Text($0.rawValue).tag($0) }
                    }
                    .pickerStyle(.segmented)
                }
            }
            .navigationTitle("Filters")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Reset") { draft = SearchFilters() }
                        .disabled(draft == SearchFilters())
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") {
                        filters = draft
                        dismiss()
                    }
                    .bold()
                }
            }
            .safeAreaInset(edge: .bottom) {
                Button {
                    filters = draft
                    dismiss()
                } label: {
                    Text(count == 1 ? "Show 1 Recipe" : "Show \(count) Recipes")
                }
                .buttonStyle(PrimaryButtonStyle())
                .disabled(count == 0)
                .padding()
                .background(.bar)
            }
        }
        .tint(.orange)
        .presentationDetents([.medium, .large])
        .onAppear { draft = filters }
    }
}

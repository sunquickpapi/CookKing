import SwiftUI

/// The user's saved recipes, as a grid of photo cards.
struct FavoritesView: View {
    @Environment(RecipeLibrary.self) private var library
    @Environment(UserData.self) private var userData
    @Environment(AppRouter.self) private var router
    @State private var sort = FavoriteSort.recent
    @State private var cuisine: String?
    /// The last removed favorite, kept for a few seconds so it can be undone.
    @State private var removed: (recipe: Recipe, index: Int)?
    @State private var undoTimer: Task<Void, Never>?

    private let columns = [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)]

    /// Saved recipes in the order they were added, newest first.
    private var saved: [Recipe] { library.recipes(ids: userData.favoriteIDs.reversed()) }

    private var shown: [Recipe] {
        let filtered = saved.filter { recipe in cuisine.map(recipe.cuisines.contains) ?? true }
        switch sort {
        case .recent: return filtered
        case .name: return filtered.sorted { $0.name.localizedCompare($1.name) == .orderedAscending }
        case .quickest: return filtered.sorted { ($0.minutes ?? .max) < ($1.minutes ?? .max) }
        }
    }

    private var cuisines: [String] {
        Set(saved.flatMap(\.cuisines)).sorted()
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                LargeHeader(eyebrow: "Your collection", subtitle: countText) {
                    Text("Favorites")
                } buttons: {
                    if !saved.isEmpty { sortMenu }
                }
                if saved.isEmpty {
                    emptyState
                } else {
                    if saved.count >= 2 { surpriseButton }
                    if saved.count >= 4 && cuisines.count > 1 { cuisineChips }
                    LazyVGrid(columns: columns, spacing: 12) {
                        ForEach(shown) { recipe in
                            FavoriteTile(recipe: recipe, open: { router.favoritesPath.append($0) },
                                         onRemove: { remove(recipe) })
                        }
                    }
                    .padding(.horizontal)
                }
            }
            .padding(.bottom, 80)
        }
        .collapsingHeader {
            if !saved.isEmpty { sortMenu }
        }
        .overlay(alignment: .bottom) {
            if let removed { undoBar(for: removed.recipe) }
        }
        .onChange(of: cuisines) {
            // Clears a filter whose last dish was removed.
            if let cuisine, !cuisines.contains(cuisine) { self.cuisine = nil }
        }
    }

    // MARK: Parts

    private var countText: String? {
        switch saved.count {
        case 0: nil
        case 1: "1 saved recipe"
        default: "\(saved.count) saved recipes"
        }
    }

    private var sortMenu: some View {
        Menu {
            Picker("Sort by", selection: $sort) {
                ForEach(FavoriteSort.allCases, id: \.self) { option in
                    Label(option.title, systemImage: option.icon).tag(option)
                }
            }
        } label: {
            HeaderIcon(systemName: "arrow.up.arrow.down")
        }
        .accessibilityLabel("Sort favorites")
    }

    private var surpriseButton: some View {
        Button {
            if let pick = saved.randomElement() {
                router.favoritesPath.append(.recipe(id: pick.id))
            }
        } label: {
            HStack(spacing: 12) {
                Image(systemName: "dice.fill")
                    .font(.title2)
                    .foregroundStyle(.white)
                    .frame(width: 48, height: 48)
                    .background(Color.orange)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Surprise Me").font(.headline).foregroundStyle(Color.primary)
                    Text("Can't decide? Let Cook King pick one of your favorites.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.leading)
                }
                Spacer(minLength: 0)
            }
            .padding(12)
            .contentShape(Rectangle())
            .cardStyle()
        }
        .buttonStyle(.plain)
        .padding(.horizontal)
    }

    private var cuisineChips: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack {
                chip("All", isSelected: cuisine == nil) { cuisine = nil }
                ForEach(cuisines, id: \.self) { name in
                    chip(name, isSelected: cuisine == name) { cuisine = name }
                }
            }
            .padding(.horizontal)
        }
    }

    private func chip(_ title: String, isSelected: Bool, action: @escaping () -> Void) -> some View {
        Button(title) { withAnimation(.snappy) { action() } }
            .font(.subheadline.weight(.semibold))
            .padding(.horizontal, 14)
            .padding(.vertical, 8)
            .foregroundStyle(isSelected ? Color.white : Color.primary)
            .background(isSelected ? Color.orange : Color.card)
            .clipShape(Capsule())
            .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private var emptyState: some View {
        VStack(spacing: 16) {
            Image(systemName: "heart.fill")
                .font(.system(size: 44))
                .foregroundStyle(.orange)
                .frame(width: 100, height: 100)
                .background(Color.orange.opacity(0.15))
                .clipShape(Circle())
                .accessibilityHidden(true)
            Text("No favorites yet").font(.title2.bold())
            Text("Tap the heart on any recipe to keep it here, ready for next time.")
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
            Button {
                router.favoritesPath.append(.explore(query: nil))
            } label: {
                Text("Explore Recipes")
                    .font(.headline)
                    .foregroundStyle(.white)
                    .padding(.horizontal, 28)
                    .frame(minHeight: 50)
                    .background(Color.orange)
                    .clipShape(Capsule())
            }
            .buttonStyle(.plain)
        }
        .frame(maxWidth: .infinity)
        .padding(.horizontal, 32)
        .padding(.top, 60)
    }

    private func undoBar(for recipe: Recipe) -> some View {
        HStack(spacing: 12) {
            Text("Removed \(recipe.name)")
                .font(.subheadline.weight(.medium))
                .lineLimit(1)
            Spacer(minLength: 0)
            Button("Undo") { undo() }
                .font(.subheadline.bold())
                .foregroundStyle(.orange)
        }
        .foregroundStyle(.white)
        .padding(.horizontal, 18)
        .padding(.vertical, 14)
        .background(Color.black.opacity(0.85))
        .clipShape(Capsule())
        .padding(.horizontal)
        .padding(.bottom, 12)
        .transition(.move(edge: .bottom).combined(with: .opacity))
    }

    // MARK: Actions

    private func remove(_ recipe: Recipe) {
        guard let index = userData.removeFavorite(recipe) else { return }
        withAnimation(.snappy) { removed = (recipe, index) }
        undoTimer?.cancel()
        undoTimer = Task {
            try? await Task.sleep(for: .seconds(4))
            guard !Task.isCancelled else { return }
            withAnimation(.snappy) { removed = nil }
        }
    }

    private func undo() {
        guard let removed else { return }
        undoTimer?.cancel()
        withAnimation(.snappy) {
            userData.restoreFavorite(removed.recipe, at: removed.index)
            self.removed = nil
        }
    }
}

enum FavoriteSort: CaseIterable {
    case recent, name, quickest

    var title: String {
        switch self {
        case .recent: "Recently Added"
        case .name: "Name (A–Z)"
        case .quickest: "Quickest First"
        }
    }

    var icon: String {
        switch self {
        case .recent: "clock.arrow.circlepath"
        case .name: "textformat"
        case .quickest: "timer"
        }
    }
}

/// A tall photo card with the name over a soft fade, and a long-press menu.
private struct FavoriteTile: View {
    let recipe: Recipe
    let open: (Route) -> Void
    let onRemove: () -> Void

    var body: some View {
        NavigationLink(value: Route.recipe(id: recipe.id)) {
            RecipePhoto(recipe: recipe, height: 230)
                .overlay {
                    LinearGradient(colors: [.black.opacity(0), .black.opacity(0.75)],
                                   startPoint: .center, endPoint: .bottom)
                }
                .overlay(alignment: .bottomLeading) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(recipe.name)
                            .font(.headline)
                            .lineLimit(2)
                            .multilineTextAlignment(.leading)
                        Text(recipe.summary)
                            .font(.caption)
                            .opacity(0.85)
                            .lineLimit(1)
                    }
                    .foregroundStyle(.white)
                    .padding(12)
                }
                .clipShape(RoundedRectangle(cornerRadius: 20))
                .contentShape(.contextMenuPreview, RoundedRectangle(cornerRadius: 20))
        }
        .buttonStyle(.plain)
        .overlay(alignment: .topTrailing) {
            Button(action: onRemove) {
                Image(systemName: "heart.fill")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(.pink)
                    .frame(width: 30, height: 30)
                    .background(Color.card.opacity(0.9))
                    .clipShape(Circle())
                    .frame(width: 44, height: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.borderless)
            .padding(2)
            .accessibilityLabel("Remove \(recipe.name) from favorites")
        }
        .contextMenu {
            Button("Start Cooking", systemImage: "frying.pan") {
                open(.cook(recipeID: recipe.id, servingIndex: 0))
            }
            Button("Add to Meal Planner", systemImage: "calendar.badge.plus") {
                open(.mealPlanner(recipeID: recipe.id))
            }
            ShareLink(item: recipe.name) {
                Label("Share", systemImage: "square.and.arrow.up")
            }
            Button("Remove from Favorites", systemImage: "heart.slash", role: .destructive, action: onRemove)
        }
    }
}

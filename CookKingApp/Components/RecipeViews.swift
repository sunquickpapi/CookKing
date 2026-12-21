import SwiftUI

struct FavoriteButton: View {
    let recipe: Recipe
    @Environment(UserData.self) private var userData

    var body: some View {
        let isFavorite = userData.isFavorite(recipe)
        Button {
            userData.toggleFavorite(recipe)
        } label: {
            Image(systemName: isFavorite ? "heart.fill" : "heart")
                .foregroundStyle(.pink)
                .frame(width: 44, height: 44)
                .contentShape(Rectangle())
        }
        // Keeps the heart separate from the card's own tap.
        .buttonStyle(.borderless)
        .accessibilityLabel(isFavorite
            ? "Remove \(recipe.name) from favorites"
            : "Add \(recipe.name) to favorites")
    }
}

struct StarRow: View {
    let rating: Int
    var size: CGFloat = 12

    var body: some View {
        HStack(spacing: 3) {
            ForEach(1...5, id: \.self) { star in
                Image(systemName: star <= rating ? "star.fill" : "star")
                    .font(.system(size: size))
                    .foregroundStyle(.orange)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Rated \(rating) out of 5")
    }
}

/// Small card for grids and sideways lists.
struct RecipeCard: View {
    let recipe: Recipe

    var body: some View {
        NavigationLink(value: Route.recipe(id: recipe.id)) {
            VStack(alignment: .leading, spacing: 0) {
                Image(recipe.image)
                    .resizable()
                    .scaledToFill()
                    .frame(width: 160, height: 110)
                    .clipped()
                Text(recipe.name)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Color.primary)
                    .lineLimit(2, reservesSpace: true)
                    .multilineTextAlignment(.leading)
                    .padding(.leading, 10)
                    .padding(.trailing, 40)
                    .padding(.vertical, 8)
            }
            .frame(width: 160)
            .cardStyle()
        }
        .buttonStyle(.plain)
        .overlay(alignment: .bottomTrailing) { FavoriteButton(recipe: recipe) }
    }
}

/// Full-width row used on Home, Search and Favorites.
struct RecipeRow: View {
    let recipe: Recipe

    var body: some View {
        HStack(spacing: 0) {
            NavigationLink(value: Route.recipe(id: recipe.id)) {
                HStack(spacing: 15) {
                    Image(recipe.image)
                        .resizable()
                        .scaledToFill()
                        .frame(width: 110, height: 85)
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                    VStack(alignment: .leading, spacing: 6) {
                        Text(recipe.name)
                            .font(.headline)
                            .foregroundStyle(Color.primary)
                            .multilineTextAlignment(.leading)
                        Text("\(recipe.minutes) min • \(recipe.cuisines.joined(separator: ", "))")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                        StarRow(rating: recipe.rating)
                    }
                    Spacer(minLength: 0)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            FavoriteButton(recipe: recipe)
        }
        .padding(12)
        .cardStyle()
    }
}

struct FeaturedDishCard: View {
    let recipe: Recipe

    var body: some View {
        NavigationLink(value: Route.recipe(id: recipe.id)) {
            Image(recipe.image)
                .resizable()
                .scaledToFill()
                .frame(width: 300, height: 200)
                .overlay(alignment: .bottomLeading) {
                    Text(recipe.name)
                        .font(.headline)
                        .foregroundStyle(.white)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(Color.black.opacity(0.6))
                        .clipShape(RoundedRectangle(cornerRadius: 10))
                        .padding(15)
                }
                .clipShape(RoundedRectangle(cornerRadius: 15))
        }
        .buttonStyle(.plain)
    }
}

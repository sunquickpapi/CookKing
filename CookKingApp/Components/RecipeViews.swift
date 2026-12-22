import SwiftUI

struct FavoriteButton: View {
    let recipe: Recipe
    /// Adds a round background so the heart stays clear on top of a photo.
    var isOnPhoto = false
    @Environment(UserData.self) private var userData

    var body: some View {
        let isFavorite = userData.isFavorite(recipe)
        Button {
            userData.toggleFavorite(recipe)
        } label: {
            Image(systemName: isFavorite ? "heart.fill" : "heart")
                .font(.system(size: isOnPhoto ? 14 : 17, weight: .semibold))
                .foregroundStyle(.pink)
                .frame(width: 30, height: 30)
                .background(isOnPhoto ? Color.card.opacity(0.9) : Color.clear)
                .clipShape(Circle())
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

/// A recipe's photo, from the app or from the web.
struct RecipeImage: View {
    let recipe: Recipe
    var contentMode: ContentMode = .fit

    var body: some View {
        if let url = recipe.imageURL {
            AsyncImage(url: url) { phase in
                if let image = phase.image {
                    image.resizable().aspectRatio(contentMode: contentMode)
                } else {
                    // Square, like TheMealDB's photos, so the page doesn't jump.
                    Color.gray.opacity(0.15)
                        .aspectRatio(1, contentMode: contentMode)
                        .overlay {
                            if phase.error != nil {
                                Image(systemName: "fork.knife").foregroundStyle(.secondary)
                            } else {
                                ProgressView()
                            }
                        }
                }
            }
        } else {
            Image(recipe.image).resizable().aspectRatio(contentMode: contentMode)
        }
    }
}

/// A recipe photo cropped to fill its frame.
struct RecipePhoto: View {
    let recipe: Recipe
    var width: CGFloat?
    let height: CGFloat

    var body: some View {
        // The clear colour sets the size, so wide photos can't stretch the card.
        Color.clear
            .frame(width: width, height: height)
            .overlay {
                RecipeImage(recipe: recipe, contentMode: .fill)
            }
            .clipped()
            .contentShape(Rectangle())
            .accessibilityHidden(true)
    }
}

/// Small card for grids and sideways lists.
struct RecipeCard: View {
    let recipe: Recipe

    var body: some View {
        NavigationLink(value: Route.recipe(id: recipe.id)) {
            VStack(alignment: .leading, spacing: 0) {
                RecipePhoto(recipe: recipe, width: 160, height: 115)
                ZStack(alignment: .topLeading) {
                    // Invisible two-line name, so every card is the same height.
                    details(name: "A\nA").hidden()
                    details(name: recipe.name)
                }
                .padding(12)
            }
            .frame(width: 160, alignment: .leading)
            .cardStyle()
        }
        .buttonStyle(.plain)
        .overlay(alignment: .topTrailing) { FavoriteButton(recipe: recipe, isOnPhoto: true) }
    }

    private func details(name: String) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(name)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Color.primary)
                .lineLimit(2)
                .multilineTextAlignment(.leading)
            Text(recipe.summary)
                .font(.caption)
                .foregroundStyle(.secondary)
                .lineLimit(1)
        }
    }
}

/// Full-width row used on Home, Search and Favorites.
struct RecipeRow: View {
    let recipe: Recipe
    @Environment(UserData.self) private var userData

    var body: some View {
        NavigationLink(value: Route.recipe(id: recipe.id)) {
            HStack(spacing: 15) {
                RecipePhoto(recipe: recipe, width: 120, height: 90)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                VStack(alignment: .leading, spacing: 6) {
                    Text(recipe.name)
                        .font(.headline)
                        .foregroundStyle(Color.primary)
                        .multilineTextAlignment(.leading)
                    Text(recipe.summary)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                    if let rating = userData.ratings[recipe.id] {
                        StarRow(rating: rating)
                    }
                }
                Spacer(minLength: 0)
            }
            .padding(12)
            .contentShape(Rectangle())
            .cardStyle()
        }
        .buttonStyle(.plain)
        .overlay(alignment: .topLeading) {
            // Lines the heart up with the top right corner of the photo.
            FavoriteButton(recipe: recipe, isOnPhoto: true)
                .padding(.leading, 12 + 120 - 44)
                .padding(.top, 12)
        }
    }
}

struct FeaturedDishCard: View {
    let recipe: Recipe

    var body: some View {
        NavigationLink(value: Route.recipe(id: recipe.id)) {
            RecipePhoto(recipe: recipe, height: 220)
                .overlay {
                    LinearGradient(colors: [.black.opacity(0), .black.opacity(0.75)],
                                   startPoint: .center, endPoint: .bottom)
                }
                .overlay(alignment: .bottomLeading) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(recipe.name).font(.title3.bold())
                        Text(recipe.summary)
                            .font(.subheadline)
                    }
                    .foregroundStyle(.white)
                    .padding(16)
                }
                .clipShape(RoundedRectangle(cornerRadius: 20))
        }
        .buttonStyle(.plain)
        .overlay(alignment: .topTrailing) {
            FavoriteButton(recipe: recipe, isOnPhoto: true).padding(4)
        }
    }
}

import SwiftUI

struct FavoritesView: View {
    @Environment(RecipeLibrary.self) private var library
    @Environment(UserData.self) private var userData

    var body: some View {
        let recipes = library.recipes(ids: userData.favoriteIDs)
        ScrollView {
            VStack(spacing: 15) {
                Label("Favorite Meals", systemImage: "heart.fill")
                    .font(.title2.weight(.semibold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 20)
                    .padding(.vertical, 10)
                    .background(Color.pink.opacity(0.8))
                    .clipShape(Capsule())
                if recipes.isEmpty {
                    Text("No favorite meals yet!").font(.headline)
                    Text("Tap the heart on any recipe to save it here.")
                        .foregroundStyle(.secondary)
                }
                ForEach(recipes) { RecipeRow(recipe: $0) }
            }
            .frame(maxWidth: .infinity)
            .padding()
        }
        .cookKingPage()
    }
}

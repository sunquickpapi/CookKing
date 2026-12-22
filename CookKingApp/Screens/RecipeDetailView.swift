import SwiftUI

struct RecipeDetailView: View {
    let recipe: Recipe
    @Environment(UserData.self) private var userData
    @State private var servingIndex = 0

    private var serving: Serving { recipe.servings[servingIndex] }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                Text(recipe.name)
                    .font(.largeTitle.bold())
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: .infinity)

                RecipeImage(recipe: recipe)
                    .clipShape(RoundedRectangle(cornerRadius: 15))
                    .shadow(radius: 5)
                    .frame(maxWidth: .infinity)
                    .accessibilityHidden(true)

                if !recipe.description.isEmpty {
                    section("Description") { Text(recipe.description) }
                }
                if recipe.servings.count > 1 { paxPicker }
                ingredients
                section("Process") {
                    ForEach(Array(serving.method.enumerated()), id: \.offset) { index, step in
                        Text("\(index + 1). \(step)")
                    }
                }
                ratings
                if recipe.isFromMealDB { credit }

                NavigationLink(value: Route.cook(recipeID: recipe.id, servingIndex: servingIndex)) {
                    Text("START COOKING")
                }
                .buttonStyle(PrimaryButtonStyle(color: .green))
            }
            .padding()
        }
        .cookKingPage()
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                NavigationLink(value: Route.mealPlanner(recipeID: recipe.id)) {
                    Label("Add to Meal Planner", systemImage: "calendar.badge.plus")
                }
            }
            ToolbarItem(placement: .topBarTrailing) { FavoriteButton(recipe: recipe) }
        }
    }

    /// Says where an online recipe came from, with links to the original.
    private var credit: some View {
        section("Source") {
            Text("This recipe and photo come from TheMealDB, a free online recipe database. Cook King hasn't checked the amounts or steps.")
                .foregroundStyle(.secondary)
            if let url = recipe.sourceURL {
                Link(destination: url) {
                    Label("Original recipe (\(url.host() ?? "website"))", systemImage: "safari")
                }
            }
            if let url = recipe.videoURL {
                Link(destination: url) { Label("Watch the video", systemImage: "play.rectangle") }
            }
        }
    }

    private var paxPicker: some View {
        section("Choose your pax") {
            HStack(spacing: 12) {
                ForEach(recipe.servings.indices, id: \.self) { index in
                    let pax = recipe.servings[index].pax ?? index + 1
                    let isSelected = index == servingIndex
                    Button("\(pax)") { servingIndex = index }
                        .font(.title2.bold())
                        .frame(maxWidth: .infinity, minHeight: 50)
                        .foregroundStyle(isSelected ? Color.white : Color.primary)
                        .background(isSelected ? Color.orange : Color.gray.opacity(0.25))
                        .clipShape(RoundedRectangle(cornerRadius: 10))
                        .accessibilityLabel(pax == 1 ? "1 person" : "\(pax) people")
                        .accessibilityAddTraits(isSelected ? .isSelected : [])
                }
            }
            .buttonStyle(.plain)
        }
    }

    private var ingredients: some View {
        section("Ingredients") {
            if serving.ingredients.isEmpty {
                Text("The ingredient list for this dish hasn't been added yet.")
                    .foregroundStyle(.secondary)
            }
            ForEach(serving.ingredients, id: \.self) { group in
                if let title = group.title { Text(title).fontWeight(.semibold) }
                ForEach(group.items, id: \.self) { Text("• \($0)") }
            }
        }
    }

    private var ratings: some View {
        let myRating = userData.ratings[recipe.id] ?? 0
        return section("Your Rating") {
            HStack(spacing: 0) {
                Text(myRating == 0 ? "Tap to rate" : "Thanks for rating!")
                    .foregroundStyle(.secondary)
                Spacer()
                ForEach(1...5, id: \.self) { star in
                    Button {
                        userData.rate(recipe, stars: star)
                    } label: {
                        Image(systemName: star <= myRating ? "star.fill" : "star")
                            .font(.title3)
                            .foregroundStyle(.orange)
                            .frame(width: 36, height: 44)
                    }
                    .accessibilityLabel(star == 1 ? "1 star" : "\(star) stars")
                    .accessibilityAddTraits(star == myRating ? .isSelected : [])
                }
            }
        }
    }

    private func section<Content: View>(
        _ title: String, @ViewBuilder content: () -> Content
    ) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title).font(.title3.bold()).foregroundStyle(.orange)
            content()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .cardStyle()
    }
}

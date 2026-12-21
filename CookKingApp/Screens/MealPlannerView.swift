import SwiftUI

struct MealPlannerView: View {
    @Environment(RecipeLibrary.self) private var library
    @Environment(UserData.self) private var userData
    @State private var date = Date()
    @State private var selected: Recipe?
    @State private var isChoosing = false

    /// Pass a recipe to have it already chosen.
    init(recipe: Recipe? = nil) {
        _selected = State(initialValue: recipe)
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                Text("Meal Planner").font(.largeTitle.bold())
                Image("mealPlannerImage")
                    .resizable()
                    .scaledToFit()
                    .clipShape(RoundedRectangle(cornerRadius: 15))
                    .accessibilityHidden(true)
                DatePicker("Date and time", selection: $date)
                    .datePickerStyle(.graphical)
                    .padding()
                    .cardStyle(cornerRadius: 10)

                Button(selected?.name ?? "Select a Meal") { isChoosing = true }
                    .buttonStyle(PrimaryButtonStyle())
                Button("Save Meal Plan") {
                    guard let recipe = selected else { return }
                    userData.addMealPlan(recipeID: recipe.id, date: date)
                    selected = nil
                }
                .buttonStyle(PrimaryButtonStyle(color: .blue))
                .disabled(selected == nil)

                ForEach(userData.mealPlans) { plan in
                    if let recipe = library.recipe(id: plan.recipeID) {
                        SavedItemRow(title: recipe.name, date: plan.date,
                                     route: .recipe(id: recipe.id)) {
                            userData.deleteMealPlan(plan)
                        }
                    }
                }
            }
            .padding()
        }
        .cookKingPage()
        .sheet(isPresented: $isChoosing) { RecipePicker(selected: $selected) }
    }
}

private struct RecipePicker: View {
    @Binding var selected: Recipe?
    @Environment(RecipeLibrary.self) private var library
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List(library.recipes) { recipe in
                Button(recipe.name) {
                    selected = recipe
                    dismiss()
                }
            }
            .navigationTitle("Select a Meal")
            .navigationBarTitleDisplayMode(.inline)
        }
    }
}

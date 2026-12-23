import SwiftUI

/// A dish's own page: a full-width photo, quick facts, an ingredient
/// checklist and a short preview of the steps. Start Cooking stays visible.
struct RecipeDetailView: View {
    let recipe: Recipe
    @Environment(UserData.self) private var userData
    @State private var servingIndex = 0
    @State private var showFullDescription = false
    @State private var showAllSteps = false
    /// Ingredients ticked off, as "group-item" positions. Cleared when the
    /// number of people changes, because the amounts change too.
    @State private var gathered: Set<String> = []
    @State private var choseServing = false

    private let heroHeight: CGFloat = 360
    private let previewSteps = 3

    private var serving: Serving { recipe.servings[servingIndex] }
    private var itemCount: Int { serving.ingredients.reduce(0) { $0 + $1.items.count } }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                hero
                VStack(alignment: .leading, spacing: 28) {
                    header
                    if !recipe.description.isEmpty { description }
                    if recipe.servings.count > 1 { servingsStepper }
                    ingredients
                    steps
                    if recipe.isFromMealDB { credit }
                }
                .padding(.horizontal, 20)
                .padding(.top, 4)
                // Room so the last section isn't hidden behind Start Cooking.
                .padding(.bottom, 24)
            }
        }
        .ignoresSafeArea(edges: .top)
        .background(Color.groupedPage.ignoresSafeArea())
        .safeAreaInset(edge: .bottom) { startButton }
        .navigationBarTitleDisplayMode(.inline)
        // The photo runs up behind the bar, so the bar stays see-through.
        .toolbarBackground(.hidden, for: .navigationBar)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                ShareLink(item: shareText, subject: Text(recipe.name)) {
                    Label("Share", systemImage: "square.and.arrow.up")
                }
            }
            ToolbarItem(placement: .topBarTrailing) {
                NavigationLink(value: Route.mealPlanner(recipeID: recipe.id)) {
                    Label("Add to Meal Planner", systemImage: "calendar.badge.plus")
                }
            }
            ToolbarItem(placement: .topBarTrailing) { FavoriteButton(recipe: recipe) }
        }
        .onChange(of: servingIndex) { gathered = [] }
        .onAppear {
            // Opens at the number of people set in the profile, once.
            guard !choseServing else { return }
            choseServing = true
            if let index = Self.servingIndex(in: recipe, closestTo: userData.profile.servings) {
                servingIndex = index
            }
        }
    }

    /// The serving size nearest to `people`, or nil when it isn't set.
    static func servingIndex(in recipe: Recipe, closestTo people: Int?) -> Int? {
        guard let people, !recipe.servings.isEmpty else { return nil }
        return recipe.servings.indices.min { a, b in
            abs((recipe.servings[a].pax ?? a + 1) - people) < abs((recipe.servings[b].pax ?? b + 1) - people)
        }
    }

    // MARK: Photo and title

    /// Stretches when the page is pulled down.
    private var hero: some View {
        GeometryReader { proxy in
            let pull = max(0, proxy.frame(in: .scrollView).minY)
            RecipeImage(recipe: recipe, contentMode: .fill)
                .frame(width: proxy.size.width, height: heroHeight + pull)
                .clipped()
                .overlay(alignment: .top) {
                    // Keeps the back button readable on bright photos.
                    LinearGradient(colors: [.black.opacity(0.35), .clear],
                                   startPoint: .top, endPoint: .bottom)
                        .frame(height: 140)
                }
                .overlay(alignment: .bottom) {
                    LinearGradient(colors: [.clear, Color.groupedPage],
                                   startPoint: .top, endPoint: .bottom)
                        .frame(height: 90)
                }
                .offset(y: -pull)
        }
        .frame(height: heroHeight)
        .accessibilityHidden(true)
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text(recipe.cuisines.joined(separator: " • ").uppercased())
                    .font(.caption.weight(.bold))
                    .tracking(1)
                    .foregroundStyle(.orange)
                Text(recipe.name)
                    .font(.largeTitle.bold())
                    .accessibilityAddTraits(.isHeader)
            }
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    if let minutes = recipe.minutes {
                        fact("\(minutes) min", icon: "clock")
                    }
                    fact(serving.method.count == 1 ? "1 step" : "\(serving.method.count) steps",
                         icon: "list.number")
                    if itemCount > 0 {
                        fact("\(itemCount) ingredients", icon: "basket")
                    }
                    if let pax = serving.pax {
                        fact(pax == 1 ? "1 person" : "\(pax) people", icon: "person.2")
                    }
                    if let stars = userData.ratings[recipe.id] {
                        fact("Rated \(stars)", icon: "star.fill")
                    }
                }
            }
            .scrollClipDisabled()
        }
    }

    private func fact(_ text: String, icon: String) -> some View {
        Label(text, systemImage: icon)
            .font(.subheadline.weight(.medium))
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(Color.card)
            .clipShape(Capsule())
    }

    // MARK: Sections

    private var description: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(recipe.description)
                .foregroundStyle(.secondary)
                .lineLimit(showFullDescription ? nil : 3)
            if recipe.description.count > 140 {
                Button(showFullDescription ? "Less" : "More") {
                    withAnimation(.snappy) { showFullDescription.toggle() }
                }
                .font(.subheadline.weight(.semibold))
            }
        }
    }

    private var servingsStepper: some View {
        let pax = serving.pax ?? servingIndex + 1
        return HStack {
            Text("Servings").font(.headline)
            Spacer()
            HStack(spacing: 0) {
                stepButton("Fewer people", icon: "minus", enabled: servingIndex > 0) {
                    servingIndex -= 1
                }
                Text(pax == 1 ? "1 person" : "\(pax) people")
                    .font(.headline.monospacedDigit())
                    .frame(minWidth: 90)
                    .contentTransition(.numericText())
                stepButton("More people", icon: "plus",
                           enabled: servingIndex < recipe.servings.count - 1) {
                    servingIndex += 1
                }
            }
            .padding(4)
            .background(Color.card)
            .clipShape(Capsule())
        }
        .accessibilityElement(children: .contain)
    }

    private func stepButton(
        _ title: String, icon: String, enabled: Bool, action: @escaping () -> Void
    ) -> some View {
        Button {
            withAnimation(.snappy) { action() }
        } label: {
            Image(systemName: icon)
                .font(.body.weight(.semibold))
                .frame(width: 40, height: 40)
                .background(enabled ? Color.orange.opacity(0.15) : Color.clear)
                .clipShape(Circle())
        }
        .disabled(!enabled)
        .accessibilityLabel(title)
    }

    private var ingredients: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline) {
                sectionTitle("Ingredients")
                Spacer()
                if itemCount > 0 {
                    Text("\(gathered.count) of \(itemCount) ready")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .contentTransition(.numericText())
                }
            }
            if serving.ingredients.isEmpty {
                Text("The ingredient list for this dish hasn't been added yet.")
                    .foregroundStyle(.secondary)
            }
            ForEach(Array(serving.ingredients.enumerated()), id: \.offset) { groupIndex, group in
                VStack(alignment: .leading, spacing: 0) {
                    if let title = group.title {
                        Text(title.uppercased())
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.secondary)
                            .padding(.horizontal, 16)
                            .padding(.top, 14)
                            .padding(.bottom, 4)
                    }
                    ForEach(Array(group.items.enumerated()), id: \.offset) { itemIndex, item in
                        if itemIndex > 0 { Divider().padding(.leading, 52) }
                        ingredientRow(item, key: "\(groupIndex)-\(itemIndex)")
                    }
                }
                .background(Color.card)
                .clipShape(RoundedRectangle(cornerRadius: 16))
            }
        }
    }

    private func ingredientRow(_ item: String, key: String) -> some View {
        let isGathered = gathered.contains(key)
        let (amount, name) = Self.split(item)
        return Button {
            withAnimation(.snappy) {
                if isGathered { gathered.remove(key) } else { gathered.insert(key) }
            }
        } label: {
            HStack(alignment: .firstTextBaseline, spacing: 12) {
                Image(systemName: isGathered ? "checkmark.circle.fill" : "circle")
                    .font(.title3)
                    .foregroundStyle(isGathered ? Color.green : Color.secondary)
                    .frame(width: 24)
                Group {
                    if amount.isEmpty {
                        Text(name)
                    } else {
                        Text("\(Text(amount).fontWeight(.semibold)) \(name)")
                    }
                }
                .strikethrough(isGathered)
                .foregroundStyle(isGathered ? Color.secondary : Color.primary)
                .multilineTextAlignment(.leading)
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isGathered ? .isSelected : [])
        .accessibilityHint("Tick off when you have it")
    }

    private var steps: some View {
        let all = serving.method
        let shown = showAllSteps ? all : Array(all.prefix(previewSteps))
        return VStack(alignment: .leading, spacing: 14) {
            sectionTitle("Steps")
            ForEach(Array(shown.enumerated()), id: \.offset) { index, step in
                HStack(alignment: .top, spacing: 12) {
                    Text("\(index + 1)")
                        .font(.subheadline.bold())
                        .foregroundStyle(.white)
                        .frame(width: 28, height: 28)
                        .background(Color.orange)
                        .clipShape(Circle())
                        .accessibilityHidden(true)
                    Text(step)
                        .lineLimit(showAllSteps ? nil : 2)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .accessibilityLabel("Step \(index + 1). \(step)")
                }
            }
            if all.count > previewSteps {
                Button(showAllSteps ? "Show fewer steps" : "Show all \(all.count) steps") {
                    withAnimation(.snappy) { showAllSteps.toggle() }
                }
                .font(.subheadline.weight(.semibold))
            }
        }
    }

    /// Says where an online recipe came from, with links to the original.
    private var credit: some View {
        VStack(alignment: .leading, spacing: 10) {
            sectionTitle("Source")
            Text("This recipe and photo come from TheMealDB, a free online recipe database. Cook King hasn't checked the amounts or steps.")
                .font(.subheadline)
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

    private func sectionTitle(_ title: String) -> some View {
        Text(title)
            .font(.title2.bold())
            .accessibilityAddTraits(.isHeader)
    }

    // MARK: Start Cooking

    private var startButton: some View {
        NavigationLink(value: Route.cook(recipeID: recipe.id, servingIndex: servingIndex)) {
            HStack(spacing: 8) {
                Image(systemName: "frying.pan.fill")
                Text("Start Cooking")
                if let pax = serving.pax {
                    Text("· \(pax == 1 ? "1 person" : "\(pax) people")")
                        .opacity(0.85)
                }
            }
            .font(.headline)
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity, minHeight: 56)
            .background(Color.orange)
            .clipShape(Capsule())
            .shadow(color: .orange.opacity(0.35), radius: 12, y: 6)
        }
        .buttonStyle(.plain)
        .padding(.horizontal, 20)
        .padding(.bottom, 8)
    }

    // MARK: Sharing

    private var shareText: String {
        var lines = [recipe.name, ""]
        if let pax = serving.pax { lines.append("Serves \(pax)\n") }
        lines.append("Ingredients:")
        for group in serving.ingredients {
            if let title = group.title { lines.append("\(title):") }
            lines += group.items.map { "• \($0)" }
        }
        lines.append("\nSteps:")
        lines += serving.method.enumerated().map { "\($0.offset + 1). \($0.element)" }
        if let url = recipe.sourceURL { lines.append("\nOriginal recipe: \(url.absoluteString)") }
        lines.append("\nShared from Cook King")
        return lines.joined(separator: "\n")
    }

    // MARK: Amounts

    /// Splits "2 tbsp olive oil" into "2 tbsp" and "olive oil", so the amount
    /// can be bold. Items without a leading amount come back unchanged.
    static func split(_ item: String) -> (amount: String, name: String) {
        let pattern = #/^([\d½¼¾⅓⅔⅛.,/–\-\s]*\d[\d½¼¾⅓⅔⅛]*|[½¼¾⅓⅔⅛])[\s-]*(?:(?:kg|g|grams?|ml|l|litres?|liters?|tbsp|tsp|tablespoons?|teaspoons?|cups?|oz|lbs?|pounds?|cloves?|inch(?:es)?|cm|pieces?|stalks?|cans?|slices?|sprigs?|bunch(?:es)?|handfuls?|pinch(?:es)?|sticks?|leaves|sheets?|packets?|whole)\b\.?)?/#
            .ignoresCase()
        guard let match = item.prefixMatch(of: pattern) else { return ("", item) }
        let amount = String(item[match.range]).trimmingCharacters(in: .whitespaces)
        let name = String(item[match.range.upperBound...]).trimmingCharacters(in: .whitespaces)
        return name.isEmpty ? ("", item) : (amount, name)
    }
}

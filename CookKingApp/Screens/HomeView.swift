import SwiftUI

struct HomeView: View {
    @Environment(RecipeLibrary.self) private var library
    @Environment(UserData.self) private var userData
    @Environment(AppRouter.self) private var router
    @Environment(\.scenePhase) private var scenePhase
    @State private var now = Date()
    /// True once the big greeting has scrolled up under the status bar.
    @State private var isScrolled = false

    // Change this list to choose the featured dishes.
    // Pick photos at least 1000 pixels wide so they stay sharp.
    private let featuredIDs = ["ayam-masak-merah", "spaghetti-meatballs", "green-curry-chicken"]

    var body: some View {
        let meal = MealTime(date: now)
        let suggestions = Array(library.recipes(for: meal)
            .filter { !featuredIDs.contains($0.id) }
            .prefix(6))
        let shownIDs = featuredIDs + suggestions.map(\.id)
        let others = library.recipes.filter { !shownIDs.contains($0.id) }

        ScrollView {
            VStack(alignment: .leading, spacing: 28) {
                header
                if let plan = userData.nextMealPlan(after: now),
                   let recipe = library.recipe(id: plan.recipeID) {
                    NextMealCard(recipe: recipe, date: plan.date)
                        .padding(.horizontal)
                }
                VStack(alignment: .leading, spacing: 12) {
                    SectionTitle("Featured Dishes").padding(.horizontal)
                    FeaturedCarousel(recipes: library.recipes(ids: featuredIDs))
                }
                VStack(alignment: .leading, spacing: 12) {
                    HStack(alignment: .firstTextBaseline) {
                        SectionTitle("Recommended for \(meal.title)")
                        Spacer()
                        NavigationLink("Show All", value: Route.recommended)
                    }
                    .padding(.horizontal)
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 12) {
                            ForEach(suggestions) { RecipeCard(recipe: $0) }
                        }
                        .padding(.horizontal)
                        // Leaves room for the card shadows.
                        .padding(.vertical, 6)
                    }
                }
                ExploreBanner().padding(.horizontal)
                VStack(alignment: .leading, spacing: 12) {
                    SectionTitle("More Recipes")
                    ForEach(others) { RecipeRow(recipe: $0) }
                }
                .padding(.horizontal)
            }
            .padding(.bottom)
        }
        .coordinateSpace(name: "home")
        .onPreferenceChange(HeaderBottomKey.self) { bottom in
            let scrolled = bottom < 8
            if scrolled != isScrolled {
                withAnimation(.easeInOut(duration: 0.2)) { isScrolled = scrolled }
            }
        }
        .background(Color.groupedPage.ignoresSafeArea())
        // Home draws its own header, then a slim bar once you scroll.
        .toolbar(.hidden, for: .navigationBar)
        .overlay(alignment: .top) {
            if isScrolled { compactBar.transition(.opacity) }
        }
        .onAppear { now = Date() }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { now = Date() }
        }
    }

    // MARK: Header

    /// The date, a big greeting and the account buttons, as on the App Store's
    /// Today page.
    private var header: some View {
        HStack(alignment: .bottom, spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text(dateLine)
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Text("\(greetingText), \(userData.profile.name)")
                        .font(.largeTitle.bold())
                        .lineLimit(2)
                        .minimumScaleFactor(0.7)
                    Image(systemName: greetingIcon)
                        .font(.title2)
                        .symbolRenderingMode(.multicolor)
                        .accessibilityHidden(true)
                }
                .accessibilityElement(children: .combine)
                .accessibilityAddTraits(.isHeader)
            }
            Spacer(minLength: 0)
            headerButtons
        }
        .padding(.horizontal)
        .padding(.top, 8)
        .background {
            // Reports where the header ends, so the slim bar knows when to show.
            GeometryReader { proxy in
                Color.clear.preference(key: HeaderBottomKey.self,
                                       value: proxy.frame(in: .named("home")).maxY)
            }
        }
    }

    private var headerButtons: some View {
        HStack(spacing: 10) {
            NavigationLink(value: Route.mealPlanner(recipeID: nil)) {
                Image(systemName: "calendar")
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(.orange)
                    .frame(width: 40, height: 40)
                    .background(Color.card)
                    .clipShape(Circle())
                    .shadow(color: .black.opacity(0.08), radius: 4, y: 2)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Meal Planner")

            Button {
                router.tab = .profile
            } label: {
                ProfilePicture(name: userData.profile.name, size: 40)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Profile")
        }
    }

    /// Appears once the greeting has scrolled away.
    private var compactBar: some View {
        ZStack {
            Image("logo")
                .resizable()
                .scaledToFit()
                .frame(height: 34)
                .accessibilityLabel("Cook King")
            HStack {
                Spacer()
                headerButtons.scaleEffect(0.9)
            }
        }
        .padding(.horizontal)
        .frame(height: 50)
        .frame(maxWidth: .infinity)
        .background {
            Rectangle()
                .fill(.bar)
                .ignoresSafeArea(edges: .top)
                .overlay(alignment: .bottom) { Divider() }
        }
    }

    /// "TUESDAY, 22 DECEMBER", plus today's next planned meal if there is one.
    private var dateLine: String {
        var line = now.formatted(.dateTime.weekday(.wide).day().month(.wide))
        if let plan = userData.nextMealPlan(after: now),
           Calendar.current.isDateInToday(plan.date),
           let recipe = library.recipe(id: plan.recipeID) {
            line += " · Next: \(recipe.name) \(plan.date.formatted(date: .omitted, time: .shortened))"
        }
        return line.uppercased()
    }

    private var greetingIcon: String {
        switch Calendar.current.component(.hour, from: now) {
        case 5..<12: "sun.max.fill"
        case 12..<18: "sun.haze.fill"
        default: "moon.stars.fill"
        }
    }

    private var greetingText: String {
        switch Calendar.current.component(.hour, from: now) {
        case 5..<12: "Good morning"
        case 12..<18: "Good afternoon"
        default: "Good evening"
        }
    }
}

/// Where the bottom of the Home header is, as you scroll.
private struct HeaderBottomKey: PreferenceKey {
    static var defaultValue: CGFloat = .infinity

    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) {
        value = nextValue()
    }
}

private struct SectionTitle: View {
    let title: String

    init(_ title: String) {
        self.title = title
    }

    var body: some View {
        Text(title)
            .font(.title3.bold())
            .accessibilityAddTraits(.isHeader)
    }
}

/// Swipeable full-width dishes with page dots underneath.
private struct FeaturedCarousel: View {
    let recipes: [Recipe]
    @State private var currentID: String?

    var body: some View {
        VStack(spacing: 12) {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 12) {
                    ForEach(recipes) { recipe in
                        FeaturedDishCard(recipe: recipe)
                            .containerRelativeFrame(.horizontal)
                    }
                }
                .scrollTargetLayout()
            }
            .contentMargins(.horizontal, 16, for: .scrollContent)
            .scrollTargetBehavior(.viewAligned)
            .scrollPosition(id: $currentID)

            HStack(spacing: 6) {
                ForEach(recipes) { recipe in
                    let isCurrent = recipe.id == (currentID ?? recipes.first?.id)
                    Capsule()
                        .fill(isCurrent ? Color.orange : Color.gray.opacity(0.35))
                        .frame(width: isCurrent ? 18 : 7, height: 7)
                }
            }
            .frame(maxWidth: .infinity)
            .animation(.snappy, value: currentID)
            .accessibilityHidden(true)
        }
    }
}

/// Opens dishes from around the world.
private struct ExploreBanner: View {
    var body: some View {
        NavigationLink(value: Route.explore(query: nil)) {
            HStack(spacing: 14) {
                Image(systemName: "globe.asia.australia.fill")
                    .font(.title)
                    .foregroundStyle(.white)
                    .frame(width: 56, height: 56)
                    .background(Color.orange)
                    .clipShape(RoundedRectangle(cornerRadius: 14))
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Explore World Dishes")
                        .font(.headline)
                        .foregroundStyle(Color.primary)
                    Text("Hundreds more recipes, from Malaysian to Mexican")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                Spacer(minLength: 0)
                Image(systemName: "chevron.right")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(.tertiary)
                    .accessibilityHidden(true)
            }
            .padding(12)
            .contentShape(Rectangle())
            .cardStyle()
        }
        .buttonStyle(.plain)
    }
}

/// The next dish from the Meal Planner.
private struct NextMealCard: View {
    let recipe: Recipe
    let date: Date

    var body: some View {
        NavigationLink(value: Route.recipe(id: recipe.id)) {
            HStack(spacing: 14) {
                RecipePhoto(recipe: recipe, width: 60, height: 60)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                VStack(alignment: .leading, spacing: 2) {
                    Text("Next meal • \(dateText)")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.orange)
                    Text(recipe.name)
                        .font(.headline)
                        .foregroundStyle(Color.primary)
                        .lineLimit(1)
                }
                Spacer(minLength: 0)
                Image(systemName: "chevron.right")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(.tertiary)
                    .accessibilityHidden(true)
            }
            .padding(12)
            .contentShape(Rectangle())
            .cardStyle()
        }
        .buttonStyle(.plain)
    }

    private var dateText: String {
        let time = date.formatted(date: .omitted, time: .shortened)
        if Calendar.current.isDateInToday(date) { return "Today, \(time)" }
        if Calendar.current.isDateInTomorrow(date) { return "Tomorrow, \(time)" }
        return date.formatted(date: .abbreviated, time: .shortened)
    }
}

/// Every dish for a meal, starting with the current one.
struct RecommendedView: View {
    @Environment(RecipeLibrary.self) private var library
    @State private var meal = MealTime(date: Date())
    private let columns = [GridItem(.adaptive(minimum: 160), spacing: 12)]

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                Picker("Meal", selection: $meal) {
                    ForEach(MealTime.allCases, id: \.self) { Text($0.title).tag($0) }
                }
                .pickerStyle(.segmented)
                LazyVGrid(columns: columns, spacing: 12) {
                    ForEach(library.recipes(for: meal)) { RecipeCard(recipe: $0) }
                }
            }
            .padding()
        }
        .cookKingPage()
    }
}

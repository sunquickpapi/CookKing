import SwiftUI

/// The week's meals: a strip of days, then breakfast, lunch and dinner for
/// the chosen day.
struct MealPlannerView: View {
    @Environment(RecipeLibrary.self) private var library
    @Environment(UserData.self) private var userData
    @Environment(AppRouter.self) private var router

    /// A dish chosen on another page, waiting for a day and a meal.
    @State private var pending: Recipe?
    @State private var day = Calendar.current.startOfDay(for: Date())
    @State private var weekOffset = 0
    @State private var picking: MealTime?
    @State private var editing: MealPlan?
    @State private var showsMonth = false
    /// The last removed plan, kept for a few seconds so it can be undone.
    @State private var removed: MealPlan?
    @State private var undoTimer: Task<Void, Never>?
    @State private var addedCount = 0

    private let calendar = Calendar.current
    private let thisWeek = PlannerWeek(containing: Date())
    /// How far the week strip can be swiped.
    private let weekRange = -26...52

    /// True for the Planner tab, false when opened on top of another page.
    private let isTab: Bool

    /// Pass a recipe to have it ready to place on a day.
    init(recipe: Recipe? = nil, isTab: Bool = false) {
        _pending = State(initialValue: recipe)
        self.isTab = isTab
    }

    private var week: PlannerWeek { thisWeek.adding(weeks: weekOffset) }

    var body: some View {
        @Bindable var userData = userData
        let weekPlans = userData.mealPlans(from: week.start, to: week.end)

        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                LargeHeader(eyebrow: day.formatted(.dateTime.month(.wide).year()),
                            subtitle: summary(weekPlans.count)) {
                    Text("Meal Planner")
                } buttons: {
                    headerButtons
                }

                if let pending {
                    PendingDishCard(recipe: pending) {
                        withAnimation(.snappy) { self.pending = nil }
                    }
                    .padding(.horizontal)
                    .transition(.move(edge: .top).combined(with: .opacity))
                }

                weekStrip

                VStack(alignment: .leading, spacing: 14) {
                    dayTitle
                    ForEach(MealTime.allCases) { meal in
                        slot(meal)
                    }
                }
                .padding(.horizontal)

                shoppingCard(weekPlans)
                    .padding(.horizontal)

                remindersCard(isOn: $userData.mealRemindersOn)
                    .padding(.horizontal)
            }
            .padding(.bottom, 80)
        }
        .collapsingHeader(pushed: !isTab) { headerButtons }
        .sheet(item: $picking) { meal in
            DishPicker(meal: meal, day: day) { recipe, time in add(recipe, meal, at: time) }
        }
        .sheet(item: $editing) { plan in PlanEditor(plan: plan) }
        .sheet(isPresented: $showsMonth) {
            MonthSheet(day: day, range: rangeOfDays) { picked in
                withAnimation(.snappy) { day = picked }
            }
        }
        .overlay(alignment: .bottom) {
            if let removed { undoBar(for: removed) }
        }
        .sensoryFeedback(.success, trigger: addedCount)
        .onChange(of: day) {
            let offset = PlannerWeek(containing: day).weeks(since: thisWeek)
            if offset != weekOffset { weekOffset = offset }
        }
        .onChange(of: weekOffset) {
            // Keeps the same weekday selected when swiping between weeks.
            let index = calendar.dateComponents([.day], from: PlannerWeek(containing: day).start, to: day).day ?? 0
            let moved = week.days[min(max(index, 0), 6)]
            if !calendar.isDate(moved, inSameDayAs: day) { day = moved }
        }
        .onChange(of: userData.mealPlans) { syncReminders() }
        .onChange(of: userData.mealRemindersOn) { syncReminders() }
        .onAppear {
            if userData.nextMealPlan(after: Date()) != nil { syncReminders() }
        }
    }

    // MARK: Header

    private var headerButtons: some View {
        HStack(spacing: 10) {
            Button { showsMonth = true } label: { HeaderIcon(systemName: "calendar") }
                .accessibilityLabel("Choose a day")
            NavigationLink(value: Route.shoppingList(week: week.start)) {
                HeaderIcon(systemName: "cart")
            }
            .accessibilityLabel("Shopping list")
        }
        .buttonStyle(.plain)
    }

    private func summary(_ count: Int) -> String {
        switch count {
        case 0: "Nothing planned for \(week.title) yet"
        case 1: "1 meal planned for \(week.title)"
        default: "\(count) meals planned for \(week.title)"
        }
    }

    private var rangeOfDays: ClosedRange<Date> {
        let first = thisWeek.adding(weeks: weekRange.lowerBound).start
        let last = calendar.date(byAdding: .day, value: -1,
                                 to: thisWeek.adding(weeks: weekRange.upperBound).end) ?? first
        return first...last
    }

    // MARK: Week strip

    private var weekStrip: some View {
        TabView(selection: $weekOffset) {
            ForEach(weekRange, id: \.self) { offset in
                HStack(spacing: 6) {
                    ForEach(thisWeek.adding(weeks: offset).days, id: \.self) { date in
                        dayPill(date)
                    }
                }
                .padding(.horizontal, 12)
                .tag(offset)
            }
        }
        .tabViewStyle(.page(indexDisplayMode: .never))
        .frame(height: 84)
    }

    private func dayPill(_ date: Date) -> some View {
        let isSelected = calendar.isDate(date, inSameDayAs: day)
        let isToday = calendar.isDateInToday(date)
        let meals = Set(userData.mealPlans(on: date).map(\.meal))

        return Button {
            withAnimation(.snappy) { day = date }
        } label: {
            VStack(spacing: 6) {
                Text(date.formatted(.dateTime.weekday(.abbreviated)).uppercased())
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(isSelected ? Color.white.opacity(0.85) : Color.secondary)
                Text(date.formatted(.dateTime.day()))
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(isSelected ? Color.white : isToday ? Color.orange : Color.primary)
                HStack(spacing: 3) {
                    ForEach(MealTime.allCases) { meal in
                        Circle()
                            .fill(isSelected ? Color.white : Color.orange)
                            .frame(width: 5, height: 5)
                            .opacity(meals.contains(meal) ? 1 : 0)
                    }
                }
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 10)
            .background {
                RoundedRectangle(cornerRadius: 16)
                    .fill(isSelected ? AnyShapeStyle(Color.orange.gradient) : AnyShapeStyle(Color.card))
                    .shadow(color: isSelected ? .orange.opacity(0.35) : .black.opacity(0.06),
                            radius: isSelected ? 8 : 3, y: 2)
            }
            .contentShape(RoundedRectangle(cornerRadius: 16))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(date.formatted(date: .complete, time: .omitted))
        .accessibilityValue(meals.isEmpty ? "Nothing planned" : "\(meals.count) meals planned")
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    // MARK: Day

    private var dayTitle: some View {
        let count = userData.mealPlans(on: day).count
        let name: String
        let detail: String
        if calendar.isDateInToday(day) {
            name = "Today"
            detail = day.formatted(.dateTime.weekday(.wide).day().month(.wide))
        } else if calendar.isDateInTomorrow(day) {
            name = "Tomorrow"
            detail = day.formatted(.dateTime.weekday(.wide).day().month(.wide))
        } else if calendar.isDateInYesterday(day) {
            name = "Yesterday"
            detail = day.formatted(.dateTime.weekday(.wide).day().month(.wide))
        } else {
            name = day.formatted(.dateTime.weekday(.wide))
            detail = day.formatted(.dateTime.day().month(.wide).year())
        }
        let planned = count == 0 ? "" : count == 1 ? " · 1 dish" : " · \(count) dishes"

        return HStack(alignment: .firstTextBaseline) {
            VStack(alignment: .leading, spacing: 2) {
                Text(name).font(.title2.bold())
                Text(detail + planned)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            if !calendar.isDateInToday(day) {
                Button("Today") {
                    withAnimation(.snappy) { day = calendar.startOfDay(for: Date()) }
                }
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.orange)
                .padding(.horizontal, 14)
                .padding(.vertical, 7)
                .background(Color.orange.opacity(0.12), in: Capsule())
            }
        }
        .padding(.top, 4)
    }

    private func slot(_ meal: MealTime) -> some View {
        let plans = userData.mealPlans(on: day).filter { $0.meal == meal }

        return VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label {
                    Text(meal.title).font(.headline)
                } icon: {
                    Image(systemName: meal.icon)
                        .foregroundStyle(tint(meal))
                }
                Spacer()
                if !plans.isEmpty {
                    Button { startAdding(meal) } label: {
                        Image(systemName: "plus")
                            .font(.subheadline.bold())
                            .foregroundStyle(.orange)
                            .frame(width: 30, height: 30)
                            .background(Color.orange.opacity(0.12), in: Circle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Add another dish for \(meal.title.lowercased())")
                }
            }

            if plans.isEmpty {
                emptySlot(meal)
            } else {
                ForEach(plans) { plan in
                    if let recipe = library.recipe(id: plan.recipeID) {
                        plannedRow(plan, recipe: recipe)
                    }
                }
            }
        }
        .padding(14)
        .cardStyle()
    }

    private func tint(_ meal: MealTime) -> Color {
        switch meal {
        case .breakfast: .orange
        case .lunch: .yellow
        case .dinner: .indigo
        }
    }

    private func emptySlot(_ meal: MealTime) -> some View {
        VStack(spacing: 10) {
            Button { startAdding(meal) } label: {
                HStack(spacing: 8) {
                    Image(systemName: pending == nil ? "plus.circle.fill" : "arrow.down.circle.fill")
                    Text(pending.map { "Add \($0.name) here" } ?? "Add \(meal.title.lowercased())")
                        .lineLimit(1)
                }
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.orange)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 16)
                .background {
                    RoundedRectangle(cornerRadius: 14)
                        .strokeBorder(Color.orange.opacity(pending == nil ? 0.35 : 0.8),
                                      style: StrokeStyle(lineWidth: 1.5, dash: pending == nil ? [6, 5] : []))
                        .background(Color.orange.opacity(pending == nil ? 0.04 : 0.1),
                                    in: RoundedRectangle(cornerRadius: 14))
                }
                .contentShape(RoundedRectangle(cornerRadius: 14))
            }
            .buttonStyle(.plain)

            if pending == nil, let idea = idea(for: meal) {
                Button { add(idea, meal, at: nil) } label: {
                    HStack(spacing: 10) {
                        RecipeImage(recipe: idea, contentMode: .fill)
                            .frame(width: 30, height: 30)
                            .clipShape(Circle())
                        Text("Idea: \(Text(idea.name).fontWeight(.semibold))")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                        Spacer(minLength: 0)
                        Text("Add")
                            .font(.footnote.bold())
                            .foregroundStyle(.orange)
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Add \(idea.name) for \(meal.title.lowercased())")
            }
        }
    }

    /// A dish that suits this meal, changing from day to day.
    private func idea(for meal: MealTime) -> Recipe? {
        let options = library.recipes(for: meal)
        guard !options.isEmpty else { return nil }
        let dayNumber = calendar.ordinality(of: .day, in: .era, for: day) ?? 0
        return options[(dayNumber + meal.defaultHour) % options.count]
    }

    private func plannedRow(_ plan: MealPlan, recipe: Recipe) -> some View {
        let now = Date()
        let isPast = plan.date < now
        let reminder = MealReminders.reminderDate(for: plan, recipe: recipe)
        let facts = [plan.date.formatted(date: .omitted, time: .shortened)]
            + (recipe.minutes.map { ["\($0) min"] } ?? [])
            + Array(recipe.cuisines.prefix(1))

        return NavigationLink(value: Route.recipe(id: recipe.id)) {
            HStack(spacing: 12) {
                RecipeImage(recipe: recipe, contentMode: .fill)
                    .frame(width: 64, height: 64)
                    .clipShape(RoundedRectangle(cornerRadius: 14))
                VStack(alignment: .leading, spacing: 3) {
                    Text(recipe.name)
                        .font(.headline)
                        .lineLimit(1)
                    Text(facts.joined(separator: " · "))
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                    if userData.mealRemindersOn, reminder > now {
                        Label("Reminder \(reminder.formatted(date: .omitted, time: .shortened))",
                              systemImage: "bell.fill")
                            .font(.caption.weight(.medium))
                            .foregroundStyle(.orange)
                    }
                }
                Spacer(minLength: 0)
                Image(systemName: "chevron.right")
                    .font(.footnote.bold())
                    .foregroundStyle(.tertiary)
            }
            .opacity(isPast ? 0.6 : 1)
            .contentShape(RoundedRectangle(cornerRadius: 14))
        }
        .buttonStyle(.plain)
        .contextMenu {
            if !recipe.servings.isEmpty {
                Button("Start Cooking", systemImage: "frying.pan") {
                    router.push(.cook(recipeID: recipe.id, servingIndex: 0))
                }
            }
            Button("Change Time", systemImage: "clock") { editing = plan }
            Button("Move to Another Day", systemImage: "calendar") { editing = plan }
            Divider()
            Button("Remove", systemImage: "trash", role: .destructive) { remove(plan) }
        }
    }

    // MARK: Cards

    private func shoppingCard(_ weekPlans: [MealPlan]) -> some View {
        let items = ShoppingList.items(for: weekPlans, recipe: library.recipe(id:))
        let dishes = Set(weekPlans.map(\.recipeID)).count
        let ticked = items.filter { userData.isTicked(week.key + "|" + $0.id) }.count

        return NavigationLink(value: Route.shoppingList(week: week.start)) {
            HStack(spacing: 14) {
                Image(systemName: "cart.fill")
                    .font(.title3)
                    .foregroundStyle(.white)
                    .frame(width: 48, height: 48)
                    .background(Color.green.gradient, in: RoundedRectangle(cornerRadius: 14))
                VStack(alignment: .leading, spacing: 3) {
                    Text("Shopping List").font(.headline)
                    Group {
                        if items.isEmpty {
                            Text("Plan some meals to build this week's list")
                        } else if ticked == items.count {
                            Text("All \(items.count) items ticked off")
                        } else {
                            Text("\(items.count - ticked) items for \(dishes) \(dishes == 1 ? "dish" : "dishes") · \(week.title)")
                        }
                    }
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.85)
                }
                Spacer(minLength: 0)
                Image(systemName: "chevron.right")
                    .font(.footnote.bold())
                    .foregroundStyle(.tertiary)
            }
            .padding(14)
            .cardStyle()
            .contentShape(RoundedRectangle(cornerRadius: 20))
        }
        .buttonStyle(.plain)
    }

    private func remindersCard(isOn: Binding<Bool>) -> some View {
        Toggle(isOn: isOn) {
            HStack(spacing: 14) {
                Image(systemName: "bell.badge.fill")
                    .font(.title3)
                    .foregroundStyle(.white)
                    .frame(width: 48, height: 48)
                    .background(Color.red.gradient, in: RoundedRectangle(cornerRadius: 14))
                VStack(alignment: .leading, spacing: 3) {
                    Text("Cooking Reminders").font(.headline)
                    Text("A nudge when it's time to start cooking")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .tint(.orange)
        .padding(14)
        .cardStyle()
    }

    private func undoBar(for plan: MealPlan) -> some View {
        HStack(spacing: 12) {
            Text("Removed \(library.recipe(id: plan.recipeID)?.name ?? "meal")")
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
        .background(Color.toast)
        .clipShape(Capsule())
        .padding(.horizontal)
        .padding(.bottom, 12)
        .transition(.move(edge: .bottom).combined(with: .opacity))
    }

    // MARK: Actions

    private func startAdding(_ meal: MealTime) {
        if let pending {
            add(pending, meal, at: nil)
        } else {
            picking = meal
        }
    }

    private func add(_ recipe: Recipe, _ meal: MealTime, at time: Date?) {
        withAnimation(.snappy) {
            userData.addMealPlan(recipeID: recipe.id, date: time ?? meal.defaultDate(on: day), meal: meal)
            pending = nil
        }
        addedCount += 1
    }

    private func remove(_ plan: MealPlan) {
        withAnimation(.snappy) {
            userData.deleteMealPlan(plan)
            removed = plan
        }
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
            userData.restoreMealPlan(removed)
            self.removed = nil
        }
    }

    private func syncReminders() {
        MealReminders.sync(userData.mealPlans, isOn: userData.mealRemindersOn,
                           recipe: library.recipe(id:))
    }
}

// MARK: - Pieces

/// Shown when the planner was opened from a dish, until it is placed.
private struct PendingDishCard: View {
    let recipe: Recipe
    let onCancel: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            RecipeImage(recipe: recipe, contentMode: .fill)
                .frame(width: 52, height: 52)
                .clipShape(RoundedRectangle(cornerRadius: 12))
            VStack(alignment: .leading, spacing: 2) {
                Text("PLANNING")
                    .font(.caption2.bold())
                    .foregroundStyle(.orange)
                Text(recipe.name)
                    .font(.headline)
                    .lineLimit(1)
                Text("Pick a day, then tap a meal below")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer(minLength: 0)
            Button("Cancel", systemImage: "xmark.circle.fill", action: onCancel)
                .labelStyle(.iconOnly)
                .font(.title2)
                .foregroundStyle(.secondary)
        }
        .padding(12)
        .background(Color.orange.opacity(0.1), in: RoundedRectangle(cornerRadius: 20))
        .overlay {
            RoundedRectangle(cornerRadius: 20).strokeBorder(Color.orange.opacity(0.3))
        }
    }
}

/// Chooses a dish for one meal: favourites first, then dishes that suit it.
private struct DishPicker: View {
    let meal: MealTime
    let onPick: (Recipe, Date) -> Void
    @Environment(RecipeLibrary.self) private var library
    @Environment(UserData.self) private var userData
    @Environment(\.dismiss) private var dismiss
    @State private var time: Date
    @State private var query = ""

    init(meal: MealTime, day: Date, onPick: @escaping (Recipe, Date) -> Void) {
        self.meal = meal
        self.onPick = onPick
        _time = State(initialValue: meal.defaultDate(on: day))
    }

    var body: some View {
        let favorites = userData.favoriteIDs.reversed().compactMap(library.recipe(id:))
        let suited = library.recipes(for: meal).filter { dish in !favorites.contains { $0.id == dish.id } }
        let shown = Set((favorites + suited).map(\.id))
        let others = library.recipes.filter { !shown.contains($0.id) }

        NavigationStack {
            List {
                Section {
                    DatePicker("\(meal.title) at", selection: $time, displayedComponents: .hourAndMinute)
                }
                if query.isEmpty {
                    if !favorites.isEmpty {
                        Section("Your Favorites") { rows(favorites) }
                    }
                    if !suited.isEmpty {
                        Section("Good for \(meal.title)") { rows(suited) }
                    }
                    if !others.isEmpty {
                        Section("More Dishes") { rows(others) }
                    }
                } else {
                    let results = (favorites + suited + others).filter { $0.matches(query) }
                    Section(results.isEmpty ? "No dishes found" : "Results") { rows(results) }
                }
            }
            .searchable(text: $query, prompt: "Search dishes")
            .navigationTitle("Add \(meal.title)")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
        }
        .tint(.orange)
    }

    private func rows(_ recipes: [Recipe]) -> some View {
        ForEach(recipes) { recipe in
            Button {
                onPick(recipe, time)
                dismiss()
            } label: {
                HStack(spacing: 12) {
                    RecipeImage(recipe: recipe, contentMode: .fill)
                        .frame(width: 52, height: 52)
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                    VStack(alignment: .leading, spacing: 2) {
                        Text(recipe.name)
                            .font(.headline)
                            .foregroundStyle(Color.primary)
                            .lineLimit(1)
                        Text(recipe.summary)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    }
                    Spacer(minLength: 0)
                    Image(systemName: "plus.circle.fill")
                        .font(.title3)
                        .foregroundStyle(.orange)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
        }
    }
}

/// Changes a planned dish's meal, day or time.
private struct PlanEditor: View {
    @State var plan: MealPlan
    @Environment(RecipeLibrary.self) private var library
    @Environment(UserData.self) private var userData
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        let meal = Binding<MealTime>(
            get: { plan.meal },
            set: { newMeal in
                // Moves the time to the new meal's usual hour.
                plan.mealTime = newMeal
                plan.date = newMeal.defaultDate(on: plan.date)
            })

        NavigationStack {
            Form {
                if let recipe = library.recipe(id: plan.recipeID) {
                    Section {
                        HStack(spacing: 12) {
                            RecipeImage(recipe: recipe, contentMode: .fill)
                                .frame(width: 52, height: 52)
                                .clipShape(RoundedRectangle(cornerRadius: 12))
                            VStack(alignment: .leading, spacing: 2) {
                                Text(recipe.name).font(.headline)
                                Text(recipe.summary)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                }
                Section {
                    Picker("Meal", selection: meal) {
                        ForEach(MealTime.allCases) { Text($0.title).tag($0) }
                    }
                    .pickerStyle(.segmented)
                    DatePicker("Day", selection: $plan.date, displayedComponents: .date)
                    DatePicker("Time", selection: $plan.date, displayedComponents: .hourAndMinute)
                }
            }
            .navigationTitle("Edit Plan")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        userData.updateMealPlan(plan)
                        dismiss()
                    }
                    .bold()
                }
            }
        }
        .tint(.orange)
        .presentationDetents([.medium, .large])
    }
}

/// The full month, for jumping to a day further away.
private struct MonthSheet: View {
    let range: ClosedRange<Date>
    let onPick: (Date) -> Void
    @State private var picked: Date
    @Environment(\.dismiss) private var dismiss

    init(day: Date, range: ClosedRange<Date>, onPick: @escaping (Date) -> Void) {
        self.range = range
        self.onPick = onPick
        _picked = State(initialValue: day)
    }

    var body: some View {
        NavigationStack {
            DatePicker("Day", selection: $picked, in: range, displayedComponents: .date)
                .datePickerStyle(.graphical)
                .padding(.horizontal)
                .navigationTitle("Choose a Day")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Today") { choose(Date()) }
                    }
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Done") { choose(picked) }.bold()
                    }
                }
                .onChange(of: picked) { choose(picked) }
        }
        .tint(.orange)
        .presentationDetents([.height(520), .large])
    }

    private func choose(_ date: Date) {
        onPick(Calendar.current.startOfDay(for: date))
        dismiss()
    }
}

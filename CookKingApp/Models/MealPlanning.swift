import Foundation
import UserNotifications

extension MealTime: Identifiable {
    var id: String { rawValue }

    /// The usual time for this meal, used when a dish is first planned.
    var defaultHour: Int {
        switch self {
        case .breakfast: 8
        case .lunch: 13
        case .dinner: 19
        }
    }

    var icon: String {
        switch self {
        case .breakfast: "sun.horizon.fill"
        case .lunch: "sun.max.fill"
        case .dinner: "moon.stars.fill"
        }
    }

    /// The usual time for this meal on `day`.
    func defaultDate(on day: Date, calendar: Calendar = .current) -> Date {
        calendar.date(bySettingHour: defaultHour, minute: 0, second: 0, of: day) ?? day
    }
}

// MARK: Weeks

/// Weeks as the planner shows them, starting on the region's first weekday.
struct PlannerWeek: Hashable {
    let start: Date
    let calendar: Calendar

    init(containing date: Date, calendar: Calendar = .current) {
        self.calendar = calendar
        start = calendar.dateInterval(of: .weekOfYear, for: date)?.start
            ?? calendar.startOfDay(for: date)
    }

    var end: Date { calendar.date(byAdding: .day, value: 7, to: start) ?? start }

    var days: [Date] {
        (0..<7).compactMap { calendar.date(byAdding: .day, value: $0, to: start) }
    }

    func adding(weeks: Int) -> PlannerWeek {
        PlannerWeek(containing: calendar.date(byAdding: .day, value: 7 * weeks, to: start) ?? start,
                    calendar: calendar)
    }

    /// Whole weeks from `other` to this one.
    func weeks(since other: PlannerWeek) -> Int {
        let days = calendar.dateComponents([.day], from: other.start, to: start).day ?? 0
        return Int((Double(days) / 7).rounded())
    }

    /// A stable name such as "2026-12-21", used to save ticks per week.
    var key: String {
        let parts = calendar.dateComponents([.year, .month, .day], from: start)
        return String(format: "%04d-%02d-%02d", parts.year ?? 0, parts.month ?? 0, parts.day ?? 0)
    }

    /// "21 – 27 Dec" or "28 Dec – 3 Jan".
    var title: String {
        let last = calendar.date(byAdding: .day, value: 6, to: start) ?? start
        let sameMonth = calendar.isDate(start, equalTo: last, toGranularity: .month)
        let first = sameMonth ? start.formatted(.dateTime.day())
                              : start.formatted(.dateTime.day().month(.abbreviated))
        return "\(first) – \(last.formatted(.dateTime.day().month(.abbreviated)))"
    }
}

// MARK: Shopping list

/// One thing to buy, with how much each dish needs.
struct ShoppingItem: Identifiable, Hashable {
    struct Use: Hashable {
        let amount: String
        let dish: String
    }

    /// The simplified name, such as "garlic". Also used to save its tick.
    let id: String
    let name: String
    var uses: [Use]

    /// "1 clove for Asam Laksa · 2 cloves for Shawarma".
    var detail: String {
        uses.map { $0.amount.isEmpty ? "for \($0.dish)" : "\($0.amount) for \($0.dish)" }
            .joined(separator: " · ")
    }
}

enum ShoppingList {
    /// Every ingredient for the planned dishes, with the same ingredient from
    /// different dishes on one line. Amounts are listed per dish rather than
    /// added up, as recipes measure the same thing in different ways.
    /// A dish planned twice is shown as "×2".
    static func items(for plans: [MealPlan], recipe: (String) -> Recipe?) -> [ShoppingItem] {
        var counts: [String: Int] = [:]
        var order: [Recipe] = []
        for plan in plans {
            guard let found = recipe(plan.recipeID) else { continue }
            if counts[found.id] == nil { order.append(found) }
            counts[found.id, default: 0] += 1
        }

        var items: [String: ShoppingItem] = [:]
        for dish in order {
            let times = counts[dish.id] ?? 1
            let label = times > 1 ? "\(dish.name) ×\(times)" : dish.name
            let lines = dish.servings.first?.ingredients.flatMap(\.items) ?? []
            for line in lines {
                let (amount, name) = splitAmount(line)
                let key = simplify(name)
                guard !key.isEmpty else { continue }
                let use = ShoppingItem.Use(amount: amount, dish: label)
                if items[key] == nil {
                    items[key] = ShoppingItem(id: key, name: displayName(name), uses: [use])
                } else if items[key]?.uses.contains(use) == false {
                    items[key]?.uses.append(use)
                }
            }
        }
        return items.values.sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
    }

    /// The same list grouped by dish, for shopping one recipe at a time.
    static func itemsByDish(for plans: [MealPlan], recipe: (String) -> Recipe?) -> [(dish: Recipe, items: [ShoppingItem])] {
        var seen = Set<String>()
        return plans.compactMap { plan in
            guard let dish = recipe(plan.recipeID), seen.insert(dish.id).inserted else { return nil }
            let items = items(for: [plan], recipe: recipe)
            return items.isEmpty ? nil : (dish, items)
        }
    }

    /// Splits "2 tbsp olive oil" into "2 tbsp" and "olive oil".
    static func splitAmount(_ line: String) -> (amount: String, name: String) {
        let pattern = #/^([\d½¼¾⅓⅔⅛.,/–\-\s]*\d[\d½¼¾⅓⅔⅛]*|[½¼¾⅓⅔⅛])[\s-]*(?:(?:kg|g|grams?|ml|l|litres?|liters?|c|tbsp|tsp|tablespoons?|teaspoons?|cups?|oz|lbs?|pounds?|cloves?|inch(?:es)?|cm|pieces?|stalks?|cans?|slices?|sprigs?|bunch(?:es)?|handfuls?|pinch(?:es)?|sticks?|leaves|sheets?|packets?|whole)\b\.?)?/#
            .ignoresCase()
        guard let match = line.prefixMatch(of: pattern) else { return ("", line) }
        let amount = String(line[match.range]).trimmingCharacters(in: .whitespaces)
        let name = String(line[match.range.upperBound...]).trimmingCharacters(in: .whitespaces)
        return name.isEmpty ? ("", line) : (amount, name)
    }

    /// "Garlic (minced)" and "garlic, crushed" both become "garlic".
    static func simplify(_ name: String) -> String {
        var text = name.lowercased()
        if let cut = text.firstIndex(where: { $0 == "(" || $0 == "," }) {
            text = String(text[..<cut])
        }
        for word in ["of ", "fresh ", "optional: ", "a few ", "a pinch of ", "juice of "] where text.hasPrefix(word) {
            text.removeFirst(word.count)
        }
        for ending in [" to taste", " for serving"] where text.hasSuffix(ending) {
            text.removeLast(ending.count)
        }
        return text.split(whereSeparator: \.isWhitespace).joined(separator: " ")
    }

    /// The name without notes in brackets, starting with a capital.
    private static func displayName(_ name: String) -> String {
        var text = name
        if let cut = text.firstIndex(where: { $0 == "(" || $0 == "," }) {
            text = String(text[..<cut])
        }
        text = text.trimmingCharacters(in: .whitespaces)
        for word in ["A few ", "Optional: "] where text.hasPrefix(word) {
            text.removeFirst(word.count)
        }
        guard let first = text.first else { return name }
        return first.uppercased() + text.dropFirst()
    }

    /// The list as plain text, for sharing or pasting into Notes.
    static func text(_ items: [ShoppingItem], week: PlannerWeek) -> String {
        (["Cook King shopping list, \(week.title)", ""] + items.map { "☐ \($0.name) — \($0.detail)" })
            .joined(separator: "\n")
    }
}

// MARK: Reminders

/// Notifications that say when to start cooking a planned meal.
enum MealReminders {
    private static let prefix = "meal-plan-"
    /// iOS keeps at most 64 waiting notifications per app, and the timer needs one.
    private static let limit = 40

    /// When to remind: the dish's cooking time before the meal, or an hour
    /// for dishes without one, and never less than 15 minutes.
    static func reminderDate(for plan: MealPlan, recipe: Recipe) -> Date {
        let minutes = max(recipe.minutes ?? 60, 15)
        return plan.date.addingTimeInterval(TimeInterval(-minutes * 60))
    }

    static func message(for plan: MealPlan, recipe: Recipe) -> (title: String, body: String) {
        let time = plan.date.formatted(date: .omitted, time: .shortened)
        let meal = plan.meal.title
        let lead = recipe.minutes.map { "It takes about \($0) minutes." } ?? "Start now to eat on time."
        return ("Time to cook \(recipe.name)", "\(meal) is at \(time). \(lead)")
    }

    /// Replaces every meal reminder with one for each upcoming plan.
    static func sync(_ plans: [MealPlan], isOn: Bool, recipe: (String) -> Recipe?,
                     now: Date = Date()) {
        let upcoming: [(id: String, date: Date, title: String, body: String)] = plans.compactMap { plan in
            guard let dish = recipe(plan.recipeID) else { return nil }
            let date = reminderDate(for: plan, recipe: dish)
            guard date > now else { return nil }
            let text = message(for: plan, recipe: dish)
            return (prefix + plan.id.uuidString, date, text.title, text.body)
        }
        .sorted { $0.date < $1.date }
        .prefix(limit)
        .map { $0 }

        let center = UNUserNotificationCenter.current()
        center.getPendingNotificationRequests { requests in
            let old = requests.map(\.identifier).filter { $0.hasPrefix(prefix) }
            center.removePendingNotificationRequests(withIdentifiers: old)
            guard isOn, !upcoming.isEmpty else { return }
            center.requestAuthorization(options: [.alert, .sound]) { granted, _ in
                guard granted else { return }
                for item in upcoming {
                    let content = UNMutableNotificationContent()
                    content.title = item.title
                    content.body = item.body
                    content.sound = .default
                    let trigger = UNTimeIntervalNotificationTrigger(
                        timeInterval: max(1, item.date.timeIntervalSinceNow), repeats: false)
                    center.add(UNNotificationRequest(identifier: item.id, content: content, trigger: trigger))
                }
            }
        }
    }
}

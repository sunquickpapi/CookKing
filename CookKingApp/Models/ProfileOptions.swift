import Foundation

/// Foods the user doesn't eat. Home and Search hide dishes that have them.
enum Diet: String, Codable, CaseIterable, Identifiable {
    case vegetarian, noSeafood, noBeef

    var id: String { rawValue }

    var title: String {
        switch self {
        case .vegetarian: "Vegetarian"
        case .noSeafood: "No Seafood"
        case .noBeef: "No Beef"
        }
    }

    var detail: String {
        switch self {
        case .vegetarian: "No meat, chicken or seafood"
        case .noSeafood: "No fish, prawns, crab or fish sauce"
        case .noBeef: "No beef, steak or meatballs"
        }
    }

    var icon: String {
        switch self {
        case .vegetarian: "leaf.fill"
        case .noSeafood: "fish.fill"
        case .noBeef: "fork.knife"
        }
    }
}

enum SpiceLevel: String, Codable, CaseIterable, Identifiable {
    case mild, medium, spicy

    var id: String { rawValue }
    var title: String { rawValue.capitalized }
    /// How many chillies to show.
    var chillies: Int {
        switch self {
        case .mild: 1
        case .medium: 2
        case .spicy: 3
        }
    }
}

enum CookingSkill: String, Codable, CaseIterable, Identifiable {
    case beginner, homeCook, chef

    var id: String { rawValue }

    var title: String {
        switch self {
        case .beginner: "Beginner"
        case .homeCook: "Home Cook"
        case .chef: "Chef"
        }
    }

    var icon: String {
        switch self {
        case .beginner: "graduationcap.fill"
        case .homeCook: "frying.pan.fill"
        case .chef: "crown.fill"
        }
    }
}

/// Light or dark look. `system` follows the iPhone's own setting.
enum Appearance: String, Codable, CaseIterable, Identifiable {
    case system, light, dark

    var id: String { rawValue }

    var title: String {
        switch self {
        case .system: "Automatic"
        case .light: "Light"
        case .dark: "Dark"
        }
    }

    var icon: String {
        switch self {
        case .system: "circle.lefthalf.filled"
        case .light: "sun.max.fill"
        case .dark: "moon.fill"
        }
    }
}

// MARK: Diet check

/// Reads a recipe's ingredients to see what it contains.
enum DietCheck {
    private static let seafood = ["prawn", "shrimp", "crab", "squid", "fish", "salmon", "mackerel",
                                  "sardine", "anchov", "ikan", "belacan", "oyster", "clam", "mussel",
                                  "cockle", "kingfish", "seafood", "tuna", "lobster", "scallop",
                                  "shellfish", "cuttlefish", "sotong", "udang", "kerang"]
    private static let beef = ["beef", "steak", "meatball", "veal", "oxtail", "daging"]
    private static let otherMeat = ["chicken", "ayam", "lamb", "mutton", "kambing", "duck", "itik",
                                    "turkey", "bacon", "pork", "lard", "sausage", "ham", "meat",
                                    "gelatin", "pepperoni", "salami"]
    private static let beefPhrases = ["minced meat", "ground meat"]

    /// True when the recipe suits every chosen diet. A recipe with no
    /// ingredient list can't be checked, so it's left out.
    static func fits(_ recipe: Recipe, _ diets: Set<Diet>) -> Bool {
        guard !diets.isEmpty else { return true }
        let lines = recipe.servings.first?.ingredients.flatMap(\.items) ?? []
        guard !lines.isEmpty else { return false }
        let text = ([recipe.name] + lines).joined(separator: " ").lowercased()
        let words = text.split(whereSeparator: { !$0.isLetter }).map(String.init)
        func has(_ stems: [String]) -> Bool { words.contains { word in stems.contains { word.hasPrefix($0) } } }

        let hasSeafood = has(seafood) || text.contains("heh ko")
        let hasBeef = has(beef) || beefPhrases.contains { text.contains($0) }
        let hasMeat = hasBeef || has(otherMeat)

        for diet in diets {
            switch diet {
            case .vegetarian: if hasMeat || hasSeafood { return false }
            case .noSeafood: if hasSeafood { return false }
            case .noBeef: if hasBeef { return false }
            }
        }
        return true
    }
}

// MARK: Checking what's typed

enum ProfileCheck {
    /// Empty is fine, as email is optional.
    static func isValidEmail(_ text: String) -> Bool {
        let email = text.trimmingCharacters(in: .whitespaces)
        guard !email.isEmpty else { return true }
        return email.wholeMatch(of: #/[^@\s]+@[^@\s]+\.[A-Za-z]{2,}/#) != nil
    }

    /// Malaysian numbers such as 012-345 6789 or +60 12-345 6789, or any
    /// international number starting with +. Empty is fine.
    static func isValidPhone(_ text: String) -> Bool {
        let trimmed = text.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty else { return true }
        guard trimmed.allSatisfy({ $0.isNumber || " -+()".contains($0) }) else { return false }
        let digits = trimmed.filter(\.isNumber)
        if digits.hasPrefix("601") { return (11...12).contains(digits.count) }
        if digits.hasPrefix("01") { return (10...11).contains(digits.count) }
        if digits.hasPrefix("0") { return (9...10).contains(digits.count) }   // landlines, such as 04-123 4567
        return trimmed.hasPrefix("+") && (8...15).contains(digits.count)
    }
}

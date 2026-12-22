import SwiftUI

struct SearchView: View {
    @Environment(RecipeLibrary.self) private var library
    @Environment(UserData.self) private var userData
    @State private var query = ""
    @State private var cuisine: String?

    var body: some View {
        let results = library.search(query, cuisine: cuisine)
        ScrollView {
            LazyVStack(spacing: 12) {
                searchBar
                cuisineChips
                if query.isEmpty && !userData.searchHistory.isEmpty { history }
                if results.isEmpty {
                    Text("No recipes found")
                        .font(.headline)
                        .foregroundStyle(.secondary)
                        .padding(.top, 40)
                }
                ForEach(results) { RecipeRow(recipe: $0) }
                NavigationLink(value: Route.explore(query: query.isEmpty ? nil : query)) {
                    Label(query.isEmpty
                          ? "Explore dishes from around the world"
                          : "Search world dishes for “\(query)”",
                          systemImage: "globe")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding()
                        .cardStyle()
                }
                .buttonStyle(.plain)
                .foregroundStyle(.orange)
            }
            .padding()
        }
        .scrollDismissesKeyboard(.immediately)
        .cookKingPage()
    }

    private var searchBar: some View {
        HStack {
            Image(systemName: "magnifyingglass").foregroundStyle(.secondary)
            TextField("Search", text: $query)
                .submitLabel(.search)
                .autocorrectionDisabled()
                .onSubmit { userData.addSearch(query) }
            if !query.isEmpty {
                Button("Clear", systemImage: "xmark.circle.fill") { query = "" }
                    .labelStyle(.iconOnly)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(12)
        .cardStyle(cornerRadius: 10)
    }

    private var cuisineChips: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack {
                ForEach(library.cuisines, id: \.self) { name in
                    let isSelected = cuisine == name
                    Button(name) { cuisine = isSelected ? nil : name }
                        .font(.subheadline.weight(.semibold))
                        .padding(.horizontal, 14)
                        .padding(.vertical, 8)
                        .foregroundStyle(isSelected ? Color.white : Color.primary)
                        .background(isSelected ? Color.orange : Color.card)
                        .clipShape(Capsule())
                        .accessibilityAddTraits(isSelected ? .isSelected : [])
                }
            }
        }
    }

    private var history: some View {
        VStack(alignment: .leading) {
            HStack {
                Text("Search History").font(.headline).foregroundStyle(.secondary)
                Spacer()
                Button("Clear") { userData.clearSearchHistory() }
            }
            ScrollView(.horizontal, showsIndicators: false) {
                HStack {
                    ForEach(userData.searchHistory, id: \.self) { text in
                        Button(text) { query = text }
                            .foregroundStyle(Color.primary)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
                            .background(Color.orange.opacity(0.3))
                            .clipShape(Capsule())
                    }
                }
            }
        }
    }
}

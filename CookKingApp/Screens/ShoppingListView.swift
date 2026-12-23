import SwiftUI

/// Everything to buy for one week's planned meals, ticked off while shopping.
struct ShoppingListView: View {
    let week: PlannerWeek
    @Environment(RecipeLibrary.self) private var library
    @Environment(UserData.self) private var userData
    @State private var byDish = false

    var body: some View {
        let plans = userData.mealPlans(from: week.start, to: week.end)
        let items = ShoppingList.items(for: plans, recipe: library.recipe(id:))
        let ticked = items.filter { isTicked($0) }.count

        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                LargeHeader(eyebrow: week.title, subtitle: subtitle(items.count, ticked: ticked)) {
                    Text("Shopping List")
                } buttons: {
                    headerButtons(items)
                }

                if items.isEmpty {
                    emptyState
                } else {
                    progress(ticked: ticked, of: items.count)
                        .padding(.horizontal)

                    Picker("Group", selection: $byDish) {
                        Text("All Items").tag(false)
                        Text("By Dish").tag(true)
                    }
                    .pickerStyle(.segmented)
                    .padding(.horizontal)

                    if byDish {
                        ForEach(ShoppingList.itemsByDish(for: plans, recipe: library.recipe(id:)), id: \.dish.id) { group in
                            section(title: group.dish.name, recipe: group.dish, items: group.items, showsDishes: false)
                        }
                    } else {
                        let left = items.filter { !isTicked($0) }
                        let done = items.filter { isTicked($0) }
                        if !left.isEmpty {
                            section(title: "To Buy", recipe: nil, items: left, showsDishes: true)
                        }
                        if !done.isEmpty {
                            section(title: "In the Basket", recipe: nil, items: done, showsDishes: true)
                        }
                    }

                    Text("Amounts are for one batch of each dish, as written in its recipe.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .padding(.horizontal)
                }
            }
            .padding(.bottom, 40)
        }
        .collapsingHeader(pushed: true) { headerButtons(items) }
        .sensoryFeedback(.selection, trigger: ticked)
    }

    // MARK: Pieces

    @ViewBuilder
    private func headerButtons(_ items: [ShoppingItem]) -> some View {
        if !items.isEmpty {
            HStack(spacing: 10) {
                Menu {
                    ShareLink(item: ShoppingList.text(items.filter { !isTicked($0) }, week: week)) {
                        Label("Share List", systemImage: "square.and.arrow.up")
                    }
                    Button("Untick All", systemImage: "arrow.counterclockwise") {
                        withAnimation(.snappy) { userData.clearTicks(week: week.key) }
                    }
                } label: {
                    HeaderIcon(systemName: "ellipsis")
                }
                .accessibilityLabel("More")
            }
        }
    }

    private func subtitle(_ count: Int, ticked: Int) -> String {
        if count == 0 { return "Nothing to buy yet" }
        if ticked == count { return "Everything's in the basket" }
        return "\(count - ticked) of \(count) items left to buy"
    }

    private func progress(ticked: Int, of total: Int) -> some View {
        let fraction = total == 0 ? 0 : Double(ticked) / Double(total)
        return VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(ticked == total ? "All done" : "\(Int((fraction * 100).rounded()))% done")
                    .font(.subheadline.weight(.semibold))
                Spacer()
                Text("\(ticked)/\(total)")
                    .font(.subheadline.monospacedDigit())
                    .foregroundStyle(.secondary)
            }
            GeometryReader { proxy in
                ZStack(alignment: .leading) {
                    Capsule().fill(Color.gray.opacity(0.2))
                    Capsule()
                        .fill(Color.green.gradient)
                        .frame(width: max(8, proxy.size.width * fraction))
                        .opacity(ticked == 0 ? 0 : 1)
                }
            }
            .frame(height: 8)
            .animation(.snappy, value: fraction)
        }
        .padding(14)
        .cardStyle()
    }

    private func section(title: String, recipe: Recipe?, items: [ShoppingItem], showsDishes: Bool) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 10) {
                if let recipe {
                    RecipeImage(recipe: recipe, contentMode: .fill)
                        .frame(width: 28, height: 28)
                        .clipShape(Circle())
                }
                Text(title).font(.title3.bold())
                Spacer()
                Text("\(items.count)")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            .padding(.horizontal)

            VStack(spacing: 0) {
                ForEach(Array(items.enumerated()), id: \.element.id) { index, item in
                    if index > 0 { Divider().padding(.leading, 52) }
                    row(item, showsDishes: showsDishes)
                }
            }
            .cardStyle()
            .padding(.horizontal)
        }
    }

    private func row(_ item: ShoppingItem, showsDishes: Bool) -> some View {
        let isDone = isTicked(item)
        let detail = showsDishes ? item.detail
                                 : item.uses.map(\.amount).filter { !$0.isEmpty }.joined(separator: " + ")

        return Button {
            withAnimation(.snappy) { userData.toggleTick(key(item)) }
        } label: {
            HStack(alignment: .firstTextBaseline, spacing: 12) {
                Image(systemName: isDone ? "checkmark.circle.fill" : "circle")
                    .font(.title3)
                    .foregroundStyle(isDone ? Color.green : Color.secondary)
                    .frame(width: 24)
                VStack(alignment: .leading, spacing: 3) {
                    Text(item.name)
                        .font(.body.weight(.medium))
                        .strikethrough(isDone)
                        .foregroundStyle(isDone ? Color.secondary : Color.primary)
                    if !detail.isEmpty {
                        Text(detail)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.leading)
                    }
                }
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isDone ? .isSelected : [])
        .accessibilityHint("Tick off when it's in your basket")
    }

    private var emptyState: some View {
        VStack(spacing: 14) {
            Image(systemName: "cart")
                .font(.system(size: 54, weight: .light))
                .foregroundStyle(.orange)
            Text("Nothing to buy yet")
                .font(.title3.bold())
            Text("Plan some meals for this week and their ingredients will appear here.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.horizontal, 32)
        .padding(.top, 60)
    }

    // MARK: Ticks

    private func key(_ item: ShoppingItem) -> String { week.key + "|" + item.id }
    private func isTicked(_ item: ShoppingItem) -> Bool { userData.isTicked(key(item)) }
}

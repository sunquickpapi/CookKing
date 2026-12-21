import SwiftUI

/// The Profile tab: the user's account, saved items, preferences and support.
struct ProfileView: View {
    @Environment(UserData.self) private var userData
    @Environment(AppRouter.self) private var router
    @State private var showLogoutAlert = false

    var body: some View {
        @Bindable var userData = userData
        List {
            Section {
                NavigationLink(value: Route.editProfile) { account }
            }
            Section("My Kitchen") {
                link("Meal Planner", icon: "calendar", color: .red, to: .mealPlanner(recipeID: nil),
                     count: userData.mealPlans.count)
                link("My List", icon: "list.bullet", color: .orange, to: .myList,
                     count: userData.notes.count)
            }
            Section("Preferences") {
                Toggle(isOn: $userData.timerAlertsOn) {
                    RowLabel(title: "Timer Alerts", icon: "bell.fill", color: .red)
                }
                Toggle(isOn: $userData.isDarkModeOn) {
                    RowLabel(title: "Dark Mode", icon: "moon.fill", color: .indigo)
                }
                link("Language & Region", icon: "globe", color: .blue, to: .languageRegion)
                link("Plans", icon: "crown.fill", color: .yellow, to: .plans)
            }
            Section("Support") {
                link("Help & Support", icon: "questionmark", color: .green, to: .help)
                link("Leave Feedback", icon: "envelope.fill", color: .blue, to: .feedback)
                link("About", icon: "info", color: .gray, to: .about)
            }
            Section {
                Button("Log Out", role: .destructive) { showLogoutAlert = true }
                    .foregroundStyle(.red)
                    .frame(maxWidth: .infinity)
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle("Profile")
        .alert("Are you sure you want to log out?", isPresented: $showLogoutAlert) {
            Button("Cancel", role: .cancel) {}
            Button("Log Out", role: .destructive) {
                router.goHome()
                userData.logOut()
            }
        } message: {
            Text("Your favorites, notes and meal plans stay on this device.")
        }
    }

    private var account: some View {
        HStack(spacing: 14) {
            ProfilePicture(name: userData.profile.name, size: 60)
            VStack(alignment: .leading, spacing: 2) {
                Text(userData.profile.name)
                    .font(.title3.weight(.semibold))
                    .lineLimit(1)
                Text(userData.profile.email.isEmpty ? "Edit your profile" : userData.profile.email)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
        }
        .padding(.vertical, 4)
    }

    /// Shows `count` on the right when there is something saved.
    private func link(
        _ title: String, icon: String, color: Color, to route: Route, count: Int = 0
    ) -> some View {
        NavigationLink(value: route) {
            HStack {
                RowLabel(title: title, icon: icon, color: color)
                Spacer()
                if count > 0 {
                    Text("\(count)").foregroundStyle(.secondary)
                }
            }
        }
    }
}

/// A title with a coloured icon tile, as in the Settings app.
private struct RowLabel: View {
    let title: String
    let icon: String
    let color: Color

    var body: some View {
        HStack(spacing: 14) {
            Image(systemName: icon)
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(.white)
                .frame(width: 30, height: 30)
                .background(color)
                .clipShape(RoundedRectangle(cornerRadius: 7))
                .accessibilityHidden(true)
            Text(title)
        }
    }
}

/// The first letter of the user's name in a circle.
struct ProfilePicture: View {
    let name: String
    let size: CGFloat

    var body: some View {
        Text(String(name.prefix(1)).uppercased())
            .font(.system(size: size * 0.45, weight: .semibold))
            .foregroundStyle(.white)
            .frame(width: size, height: size)
            .background(Color.orange)
            .clipShape(Circle())
            .accessibilityHidden(true)
    }
}

struct PlansView: View {
    var body: some View {
        List {
            Section("Freemium (your plan)") {
                Label("View Recipes", systemImage: "book.fill")
                Label("Save Favorite Recipes", systemImage: "star")
                Label("Search Recipes", systemImage: "magnifyingglass")
            }
            Section {
                Label("Everything in Freemium", systemImage: "checkmark")
                Label("Upload Your Own Recipes", systemImage: "square.and.arrow.up.fill")
                Label("Access Exclusive Recipes", systemImage: "lock.fill")
            } header: {
                Text("Premium (RM70 monthly)")
            } footer: {
                Text("Premium isn't available yet.")
            }
        }
        .navigationTitle("Plans")
        .navigationBarTitleDisplayMode(.inline)
    }
}

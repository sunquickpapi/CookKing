import SwiftUI

struct SidebarView: View {
    @Binding var isVisible: Bool
    @Environment(UserData.self) private var userData
    @Environment(AppRouter.self) private var router
    @State private var showLogoutAlert = false

    var body: some View {
        ZStack(alignment: .leading) {
            Color.black.opacity(0.4)
                .ignoresSafeArea()
                .onTapGesture { close() }
                .accessibilityHidden(true)

            ScrollView {
                VStack(alignment: .leading, spacing: 15) {
                    Button("Close menu", systemImage: "xmark.circle.fill") { close() }
                        .labelStyle(.iconOnly)
                        .font(.title2)
                        .foregroundStyle(.orange)

                    VStack(spacing: 8) {
                        Image(systemName: "person.crop.circle.fill")
                            .resizable()
                            .scaledToFit()
                            .foregroundStyle(.orange)
                            .frame(width: 80, height: 80)
                            .accessibilityHidden(true)
                        Text("Welcome, \(userData.profile.name)!")
                            .font(.headline)
                            .foregroundStyle(.orange)
                        Button("Edit Profile") { open(.profile) }
                            .font(.subheadline)
                    }
                    .frame(maxWidth: .infinity)

                    Divider()

                    item("Home", icon: "house") { close() }
                    item("Favorites", icon: "heart") {
                        close()
                        router.tab = .favorites
                    }
                    item("My List", icon: "pencil.and.list.clipboard") { open(.myList) }
                    item("Meal Planner", icon: "calendar") { open(.mealPlanner) }
                    item("Settings", icon: "gear") { open(.settings) }
                    item("Log Out", icon: "rectangle.portrait.and.arrow.right") {
                        showLogoutAlert = true
                    }
                }
                .padding(20)
            }
            .frame(width: 260)
            .background(Color.page)
        }
        .transition(.move(edge: .leading))
        .logoutAlert(isPresented: $showLogoutAlert)
    }

    private func item(_ title: String, icon: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Label(title, systemImage: icon)
                .font(.headline)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding()
                .cardStyle(cornerRadius: 10)
        }
        .buttonStyle(.plain)
    }

    private func open(_ route: Route) {
        close()
        router.open(route)
    }

    private func close() {
        withAnimation { isVisible = false }
    }
}

private struct LogoutAlert: ViewModifier {
    @Binding var isPresented: Bool
    @Environment(UserData.self) private var userData
    @Environment(AppRouter.self) private var router

    func body(content: Content) -> some View {
        content.alert("Are you sure you want to log out?", isPresented: $isPresented) {
            Button("Cancel", role: .cancel) {}
            Button("Log Out", role: .destructive) {
                router.goHome()
                userData.logOut()
            }
        } message: {
            Text("Your favorites, notes and meal plans stay on this device.")
        }
    }
}

extension View {
    func logoutAlert(isPresented: Binding<Bool>) -> some View {
        modifier(LogoutAlert(isPresented: isPresented))
    }
}

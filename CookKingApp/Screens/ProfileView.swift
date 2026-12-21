import SwiftUI

struct ProfileView: View {
    @Environment(UserData.self) private var userData
    @State private var draft = Profile()
    @State private var showSaved = false
    @State private var showLogoutAlert = false
    @State private var isPremiumTab = false

    private var hasName: Bool {
        !draft.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                Image(systemName: "person.crop.circle.fill")
                    .resizable()
                    .scaledToFit()
                    .foregroundStyle(.orange)
                    .frame(width: 100, height: 100)
                    .accessibilityHidden(true)

                VStack(spacing: 12) {
                    TextField("Name", text: $draft.name).textContentType(.name)
                    TextField("Email", text: $draft.email)
                        .textContentType(.emailAddress)
                        .keyboardType(.emailAddress)
                        .textInputAutocapitalization(.never)
                    TextField("Phone", text: $draft.phone)
                        .textContentType(.telephoneNumber)
                        .keyboardType(.phonePad)
                }
                .textFieldStyle(.roundedBorder)
                .padding()
                .cardStyle()

                Button("Save Changes") {
                    draft.name = draft.name.trimmingCharacters(in: .whitespacesAndNewlines)
                    userData.profile = draft
                    showSaved = true
                }
                .buttonStyle(PrimaryButtonStyle())
                .disabled(!hasName || draft == userData.profile)

                plans

                Button("Log Out") { showLogoutAlert = true }
                    .buttonStyle(PrimaryButtonStyle(color: .red))
            }
            .padding()
        }
        .cookKingPage()
        .onAppear { draft = userData.profile }
        .alert("Profile saved", isPresented: $showSaved) { Button("OK") {} }
        .logoutAlert(isPresented: $showLogoutAlert)
    }

    private var plans: some View {
        VStack(alignment: .leading, spacing: 15) {
            Picker("Plan", selection: $isPremiumTab) {
                Text("Freemium").tag(false)
                Text("Premium (RM70 monthly)").tag(true)
            }
            .pickerStyle(.segmented)
            Label("View Recipes", systemImage: "book.fill")
            Label("Save Favorite Recipes", systemImage: "star")
            Label("Search Recipes", systemImage: "magnifyingglass")
            if isPremiumTab {
                Label("Upload Your Own Recipes", systemImage: "square.and.arrow.up.fill")
                Label("Access Exclusive Recipes", systemImage: "lock.fill")
                Text("Premium isn't available yet.").foregroundStyle(.secondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .cardStyle()
    }
}

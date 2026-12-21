import SwiftUI

struct SettingsView: View {
    @Environment(UserData.self) private var userData

    var body: some View {
        @Bindable var userData = userData
        ScrollView {
            VStack(spacing: 15) {
                Text("Settings").font(.largeTitle.bold())
                link(.profile, icon: "person.crop.circle", "Your Profile", "View and edit your profile")
                toggle("Timer Alerts", icon: "bell.fill", isOn: $userData.timerAlertsOn)
                toggle("Dark Mode", icon: "moon.fill", isOn: $userData.isDarkModeOn)
                link(.about, icon: "newspaper", "About", "A little bit of something")
                link(.feedback, icon: "paperplane", "Leave Feedback", "Help us improve")
                link(.languageRegion, icon: "globe", "Language & Region", "Set your preferred language")
                link(.help, icon: "questionmark.circle", "Help & Support", "Get assistance")
            }
            .padding()
        }
        .cookKingPage()
    }

    private func toggle(_ title: String, icon: String, isOn: Binding<Bool>) -> some View {
        Toggle(isOn: isOn) { Label(title, systemImage: icon) }
            .tint(.orange)
            .padding()
            .cardStyle(cornerRadius: 10)
    }

    private func link(_ route: Route, icon: String, _ title: String, _ detail: String) -> some View {
        NavigationLink(value: route) {
            HStack(spacing: 15) {
                Image(systemName: icon).font(.title2).foregroundStyle(.orange).frame(width: 32)
                VStack(alignment: .leading) {
                    Text(title).font(.headline)
                    Text(detail).font(.subheadline).foregroundStyle(.secondary)
                }
                Spacer()
                Image(systemName: "chevron.right").foregroundStyle(.secondary)
            }
            .contentShape(Rectangle())
            .padding()
            .cardStyle(cornerRadius: 10)
        }
        .buttonStyle(.plain)
    }
}

struct LanguageRegionView: View {
    @Environment(UserData.self) private var userData
    private let languages = ["English", "Spanish", "French", "German", "Italian"]
    private let regions = ["Malaysia", "United States", "United Kingdom", "Canada", "Australia", "India"]

    var body: some View {
        @Bindable var userData = userData
        Form {
            Section {
                Picker("Language", selection: $userData.language) {
                    ForEach(languages, id: \.self) { Text($0).tag($0) }
                }
                Picker("Region", selection: $userData.region) {
                    ForEach(regions, id: \.self) { Text($0).tag($0) }
                }
            } footer: {
                Text("Your choice is saved, but Cook King is only in English for now.")
            }
        }
        .scrollContentBackground(.hidden)
        .cookKingPage()
    }
}

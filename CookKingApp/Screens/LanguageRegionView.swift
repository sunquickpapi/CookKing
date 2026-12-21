import SwiftUI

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

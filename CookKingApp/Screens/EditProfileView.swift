import SwiftUI

struct EditProfileView: View {
    @Environment(UserData.self) private var userData
    @Environment(\.dismiss) private var dismiss
    @State private var draft = Profile()

    private var hasName: Bool {
        !draft.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var body: some View {
        Form {
            Section {
                ProfilePicture(name: draft.name, size: 96)
                    .frame(maxWidth: .infinity)
                    .listRowBackground(Color.clear)
            }
            Section("Name") {
                TextField("Name", text: $draft.name).textContentType(.name)
            }
            Section("Contact") {
                TextField("Email", text: $draft.email)
                    .textContentType(.emailAddress)
                    .keyboardType(.emailAddress)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                TextField("Phone", text: $draft.phone)
                    .textContentType(.telephoneNumber)
                    .keyboardType(.phonePad)
            }
        }
        .navigationTitle("Edit Profile")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button("Save") {
                    draft.name = draft.name.trimmingCharacters(in: .whitespacesAndNewlines)
                    userData.profile = draft
                    dismiss()
                }
                .disabled(!hasName || draft == userData.profile)
            }
        }
        .onAppear { draft = userData.profile }
    }
}

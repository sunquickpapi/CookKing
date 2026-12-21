import SwiftUI

struct WelcomeView: View {
    var body: some View {
        ZStack {
            MinimalistBackgroundWithShapesAlt()
            Image("logo")
                .resizable()
                .scaledToFit()
                .frame(width: 180, height: 150)
                .accessibilityLabel("Cook King")
        }
    }
}

struct LoginView: View {
    @Environment(UserData.self) private var userData
    @State private var name = ""

    private var isEmpty: Bool {
        name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var body: some View {
        ZStack {
            MinimalistBackgroundWithShapes()
            VStack(spacing: 30) {
                Image("logo")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 200, height: 150)
                    .accessibilityLabel("Cook King")
                VStack(alignment: .leading, spacing: 10) {
                    Text("Enter your name")
                        .font(.headline)
                        .foregroundStyle(.orange)
                    TextField("Please enter your name...", text: $name)
                        .textContentType(.name)
                        .submitLabel(.done)
                        .onSubmit(logIn)
                        .padding()
                        .cardStyle(cornerRadius: 8)
                }
                Button("Next", action: logIn)
                    .buttonStyle(PrimaryButtonStyle())
                    .disabled(isEmpty)
            }
            .frame(maxWidth: 300)
        }
    }

    private func logIn() {
        guard !isEmpty else { return }
        userData.logIn(name: name)
    }
}

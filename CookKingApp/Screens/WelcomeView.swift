import SwiftUI

/// Opening screen. Its background matches the launch screen, so the app
/// appears to come straight to life when it opens.
struct WelcomeView: View {
    /// How long the opening animation needs before the app moves on.
    static let duration: Duration = .seconds(2.6)

    @State private var isShown = false

    var body: some View {
        ZStack {
            Color("LaunchBackground").ignoresSafeArea()
            VStack(spacing: 24) {
                AnimatedLogo(isShown: isShown)
                Text("Cook King")
                    .font(.system(size: 34, weight: .heavy, design: .rounded))
                    .foregroundStyle(.white)
                    .opacity(isShown ? 1 : 0)
                    .animation(.easeOut(duration: 0.4).delay(1.5), value: isShown)
                    .accessibilityHidden(true)
            }
            // Centres on the whole screen, like the launch screen, not just
            // the area below the status bar.
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .ignoresSafeArea()
        }
        .onAppear { isShown = true }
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

#Preview {
    WelcomeView()
}

import SwiftUI

struct AboutView: View {
    @Environment(AppRouter.self) private var router

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                Text("Welcome to CookKing!")
                    .font(.largeTitle.bold())
                    .foregroundStyle(.orange)
                VStack(spacing: 15) {
                    Text("Your Ultimate Recipe Companion").font(.title2.bold())
                    Text("CookKing helps you discover delicious recipes tailored to your taste. Explore, cook, and share your culinary creations with ease!\nWith step-by-step instructions, smart tools, and user-friendly design, it's the perfect app for food lovers and home cooks.")
                        .foregroundStyle(.secondary)
                }
                .padding()
                .cardStyle()
                Button("Get Started") { router.goHome() }
                    .buttonStyle(PrimaryButtonStyle())
            }
            .multilineTextAlignment(.center)
            .padding()
        }
        .cookKingPage()
    }
}

struct HelpSupportView: View {
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 15) {
                Text("Help & Support").font(.largeTitle.bold()).foregroundStyle(.orange)
                Text("Need assistance? We're here to help!").foregroundStyle(.secondary)
                Label(AppInfo.supportEmail, systemImage: "envelope.fill")
                Label(AppInfo.website, systemImage: "globe")
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding()
            .cardStyle()
            .padding()
        }
        .cookKingPage()
    }
}

struct FeedbackView: View {
    @Environment(\.openURL) private var openURL
    @State private var text = ""
    @State private var showMailError = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 15) {
                Text("We value your feedback!").font(.title2.bold())
                Text("Write your thoughts below. We'll open them in your mail app, ready to send.")
                    .foregroundStyle(.secondary)
                TextEditor(text: $text)
                    .scrollContentBackground(.hidden)
                    .frame(height: 200)
                    .padding(8)
                    .cardStyle(cornerRadius: 10)
                    .accessibilityLabel("Feedback")
                Button("Write Email") { send() }
                    .buttonStyle(PrimaryButtonStyle())
                    .disabled(text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }
            .padding()
        }
        .scrollDismissesKeyboard(.interactively)
        .cookKingPage()
        .alert("Couldn't open your mail app", isPresented: $showMailError) {
            Button("OK") {}
        } message: {
            Text("You can write to \(AppInfo.supportEmail) instead.")
        }
    }

    private func send() {
        guard let url = AppInfo.feedbackURL(message: text) else { return }
        openURL(url) { accepted in
            if !accepted { showMailError = true }
        }
    }
}

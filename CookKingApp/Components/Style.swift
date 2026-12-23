import SwiftUI

extension Color {
    /// White in light mode, dark grey in dark mode.
    static let card = Color(uiColor: .secondarySystemGroupedBackground)
    /// Light grey behind white cards, black in dark mode.
    static let groupedPage = Color(uiColor: .systemGroupedBackground)
    static let page = Color(uiColor: .systemBackground)
    /// Behind short messages such as "Removed · Undo": near-black in light
    /// mode, a lighter grey in dark mode so it still stands out.
    static let toast = Color(uiColor: UIColor { traits in
        traits.userInterfaceStyle == .dark
            ? UIColor(white: 0.24, alpha: 0.96)
            : UIColor(white: 0.08, alpha: 0.88)
    })
}

extension View {
    func cardStyle(cornerRadius: CGFloat = 20) -> some View {
        background(Color.card)
            .clipShape(RoundedRectangle(cornerRadius: cornerRadius))
            // A faint edge, as shadows don't show on a dark background.
            .overlay {
                RoundedRectangle(cornerRadius: cornerRadius)
                    .strokeBorder(Color.primary.opacity(0.06), lineWidth: 0.5)
            }
            .shadow(color: .black.opacity(0.1), radius: 5, x: 0, y: 2)
    }

    /// Shared page look: plain background, logo in the navigation bar.
    func cookKingPage() -> some View {
        background(Color.groupedPage.ignoresSafeArea())
            .navigationBarTitleDisplayMode(.inline)
            // Solid bar, so scrolling content doesn't show through behind the logo.
            .toolbarBackground(Color.groupedPage, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .principal) {
                    Image("logo")
                        .resizable()
                        .scaledToFit()
                        .frame(width: 50, height: 40)
                        .accessibilityLabel("Cook King")
                }
            }
    }
}

struct PrimaryButtonStyle: ButtonStyle {
    var color: Color = .orange
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .padding()
            .background(isEnabled ? color : .gray)
            .clipShape(RoundedRectangle(cornerRadius: 10))
            .opacity(configuration.isPressed ? 0.8 : 1)
    }
}

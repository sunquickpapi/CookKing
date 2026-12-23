import SwiftUI

/// A big page header in the style of the App Store's Today page: a small
/// grey line with buttons on the right, then a large title.
struct LargeHeader<Title: View, Buttons: View>: View {
    /// The small grey line, such as the date. Shown in capitals.
    let eyebrow: String
    var subtitle: String? = nil
    @ViewBuilder let title: Title
    @ViewBuilder let buttons: Buttons

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .center) {
                Text(eyebrow.uppercased())
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                Spacer(minLength: 12)
                buttons
            }
            title
                .font(.largeTitle.bold())
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .accessibilityAddTraits(.isHeader)
            if let subtitle {
                Text(subtitle)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.horizontal)
        .padding(.top, 4)
        .background {
            // Reports where the header ends, so the slim bar knows when to show.
            GeometryReader { proxy in
                Color.clear.preference(key: HeaderBottomKey.self,
                                       value: proxy.frame(in: .named(collapsingSpace)).maxY)
            }
        }
    }
}

/// A round button for the header, such as the calendar.
struct HeaderIcon: View {
    let systemName: String

    var body: some View {
        Image(systemName: systemName)
            .font(.system(size: 17, weight: .semibold))
            .foregroundStyle(.orange)
            .frame(width: 40, height: 40)
            .background(Color.card)
            .clipShape(Circle())
            .shadow(color: .black.opacity(0.08), radius: 4, y: 2)
    }
}

private let collapsingSpace = "collapsingHeader"

private struct HeaderBottomKey: PreferenceKey {
    static var defaultValue: CGFloat = .infinity

    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) {
        value = nextValue()
    }
}

/// Hides the usual top bar, and shows a slim bar with the logo once the
/// `LargeHeader` has scrolled away. Put it on the page's ScrollView.
///
/// Pages opened on top of a tab keep the system bar, so the back button and
/// swipe back still work. The logo appears in it once the header scrolls away.
private struct CollapsingHeader<Buttons: View>: ViewModifier {
    let pushed: Bool
    let buttons: Buttons
    @State private var isScrolled = false

    @ViewBuilder
    func body(content: Content) -> some View {
        let tracked = content
            .coordinateSpace(name: collapsingSpace)
            .onPreferenceChange(HeaderBottomKey.self) { bottom in
                let scrolled = bottom < 8
                if scrolled != isScrolled {
                    withAnimation(.easeInOut(duration: 0.2)) { isScrolled = scrolled }
                }
            }
            .background(Color.groupedPage.ignoresSafeArea())
        if pushed {
            tracked
                // iOS makes the bar see-through at the top and blurred once
                // content scrolls under it.
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .principal) {
                        Image("logo")
                            .resizable()
                            .scaledToFit()
                            .frame(height: 34)
                            .opacity(isScrolled ? 1 : 0)
                            .accessibilityLabel("Cook King")
                    }
                    ToolbarItem(placement: .topBarTrailing) {
                        HStack(spacing: 10) { buttons }
                            .scaleEffect(0.85)
                            .opacity(isScrolled ? 1 : 0)
                            .allowsHitTesting(isScrolled)
                    }
                }
        } else {
            tracked
                .toolbar(.hidden, for: .navigationBar)
                .overlay(alignment: .top) {
                    if isScrolled { bar.transition(.opacity) }
                }
        }
    }

    private var bar: some View {
        ZStack {
            Image("logo")
                .resizable()
                .scaledToFit()
                .frame(height: 34)
                .accessibilityLabel("Cook King")
            HStack {
                Spacer()
                buttons.scaleEffect(0.9)
            }
        }
        .padding(.horizontal)
        .frame(height: 50)
        .frame(maxWidth: .infinity)
        .background {
            Rectangle()
                .fill(.bar)
                .ignoresSafeArea(edges: .top)
                .overlay(alignment: .bottom) { Divider() }
        }
    }
}

extension View {
    /// Set `pushed` for pages opened on top of a tab, so they keep their back button.
    func collapsingHeader<Buttons: View>(pushed: Bool = false,
                                         @ViewBuilder buttons: () -> Buttons) -> some View {
        modifier(CollapsingHeader(pushed: pushed, buttons: buttons()))
    }
}

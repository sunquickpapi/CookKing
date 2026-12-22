import SwiftUI

/// The logo's coordinates: the middle of the "C" is at (0, 0).
private enum LogoArt {
    /// The visible edges of the finished logo, so the whole logo, hat
    /// included, sits in the middle of the screen. The LogoHat and LogoCrown
    /// images are drawn on this same area, already tilted into place.
    static let bounds = CGRect(x: -284.49, y: -520.33, width: 694.49, height: 692.33)
    /// The middle of the "C", which the hat and crown swing around.
    static let center = anchor(x: 0, y: 0)
    /// Where the chef hat meets the crown, so it puffs up from there.
    static let hatBase = anchor(x: -90.96, y: -317.22)

    static func anchor(x: CGFloat, y: CGFloat) -> UnitPoint {
        UnitPoint(x: (x - bounds.minX) / bounds.width, y: (y - bounds.minY) / bounds.height)
    }
}

/// The C and K, drawn as lines so they can be written in.
private struct LetterShape: Shape {
    let isC: Bool

    func path(in rect: CGRect) -> Path {
        var path = Path()
        if isC {
            path.addArc(center: .zero, radius: 130, startAngle: .degrees(-44),
                        endAngle: .degrees(44), clockwise: true)
        } else {
            path.addLines([CGPoint(x: 214, y: -130), CGPoint(x: 214, y: 130)])
            path.addLines([CGPoint(x: 362, y: -130), CGPoint(x: 232, y: 14)])
            path.addLines([CGPoint(x: 284, y: -34), CGPoint(x: 368, y: 130)])
        }
        let scale = rect.width / LogoArt.bounds.width
        return path
            .applying(CGAffineTransform(translationX: -LogoArt.bounds.minX, y: -LogoArt.bounds.minY))
            .applying(CGAffineTransform(scaleX: scale, y: scale))
    }
}

/// Writes "CK", drops the crown on top, then puffs up the chef hat.
struct AnimatedLogo: View {
    var width: CGFloat = 234
    /// Set to true to play the animation.
    let isShown: Bool

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var scale: CGFloat { width / LogoArt.bounds.width }

    var body: some View {
        ZStack {
            letter(isC: true, delay: 0.1)
            letter(isC: false, delay: 0.4)
            hatAndCrown
        }
        .frame(width: width, height: LogoArt.bounds.height * scale)
        .opacity(reduceMotion && !isShown ? 0 : 1)
        .animation(reduceMotion ? .easeOut(duration: 0.4) : nil, value: isShown)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Cook King")
    }

    /// With Reduce Motion on, every part starts in its final place.
    private var isInPlace: Bool { isShown || reduceMotion }

    private func letter(isC: Bool, delay: Double) -> some View {
        LetterShape(isC: isC)
            .trim(from: 0, to: isInPlace ? 1 : 0)
            .stroke(.white, style: StrokeStyle(lineWidth: 84 * scale, lineCap: .round, lineJoin: .round))
            .animation(.easeInOut(duration: 0.55).delay(delay), value: isShown)
    }

    private var hatAndCrown: some View {
        ZStack {
            Image("LogoCrown").resizable()
            Image("LogoHat").resizable()
                .scaleEffect(isInPlace ? 1 : 0, anchor: LogoArt.hatBase)
                .animation(.spring(response: 0.45, dampingFraction: 0.5).delay(1.2), value: isShown)
        }
        .rotationEffect(.degrees(isInPlace ? 0 : 24), anchor: LogoArt.center)
        .offset(y: isInPlace ? 0 : -500)
        .animation(.spring(response: 0.5, dampingFraction: 0.8).delay(0.8), value: isShown)
    }
}

#Preview {
    ZStack {
        Color.orange.ignoresSafeArea()
        AnimatedLogo(isShown: true)
    }
}

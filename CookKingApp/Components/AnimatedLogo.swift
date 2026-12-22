import SwiftUI

/// The logo drawn in code so each part can move by itself.
/// Coordinates match the logo artwork: the middle of the "C" is at (0, 0).
private enum LogoArt {
    /// The visible edges of the finished logo, with the "CK" letters in the
    /// middle so they line up with the text under them. The hat leans out to
    /// the left, the way it does on the artwork.
    static let bounds = CGRect(x: -285.5, y: -503.25, width: 809, height: 675.25)
    static let hatTilt = -16.0
    /// The middle of the "C", which the hat rotates around.
    static let center = anchor(x: 0, y: 0)
    /// Where the chef hat meets the crown, so it puffs up from there.
    static let hatBase = anchor(x: 0, y: -330)

    static func anchor(x: CGFloat, y: CGFloat) -> UnitPoint {
        UnitPoint(x: (x - bounds.minX) / bounds.width, y: (y - bounds.minY) / bounds.height)
    }
}

private struct LogoShape: Shape {
    enum Part { case c, k, crown, hat }
    let part: Part

    func path(in rect: CGRect) -> Path {
        var path = Path()
        switch part {
        case .c:
            path.addArc(center: .zero, radius: 130, startAngle: .degrees(-44),
                        endAngle: .degrees(44), clockwise: true)
        case .k:
            path.addLines([CGPoint(x: 214, y: -130), CGPoint(x: 214, y: 130)])
            path.addLines([CGPoint(x: 362, y: -130), CGPoint(x: 232, y: 14)])
            path.addLines([CGPoint(x: 284, y: -34), CGPoint(x: 368, y: 130)])
        case .crown:
            path.addArc(center: .zero, radius: 206, startAngle: .degrees(-119),
                        endAngle: .degrees(-61), clockwise: false)
            for (x, y) in [(122, -300), (60, -258), (0, -312), (-60, -258), (-122, -300)] {
                path.addLine(to: CGPoint(x: x, y: y))
            }
            path.closeSubpath()
        case .hat:
            path.addLines([(-108, -400), (-112, -338), (-60, -301), (0, -355), (60, -301),
                           (112, -338), (108, -400), (0, -440)].map { CGPoint(x: $0.0, y: $0.1) })
            path.closeSubpath()
        }
        return path.fitted(to: rect)
    }
}

private struct HatPuffs: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        for (x, y, r) in [(-112.0, -405.0, 66.0), (0, -436, 84), (112, -405, 66)] {
            path.addEllipse(in: CGRect(x: x - r, y: y - r, width: r * 2, height: r * 2))
        }
        return path.fitted(to: rect)
    }
}

private extension Path {
    func fitted(to rect: CGRect) -> Path {
        let scale = rect.width / LogoArt.bounds.width
        return applying(CGAffineTransform(translationX: -LogoArt.bounds.minX, y: -LogoArt.bounds.minY))
            .applying(CGAffineTransform(scaleX: scale, y: scale))
    }
}

/// Writes "CK", drops the crown on top, then puffs up the chef hat.
struct AnimatedLogo: View {
    var width: CGFloat = 245
    /// Set to true to play the animation.
    let isShown: Bool

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private let gold = Color(red: 1, green: 0.83, blue: 0.36)
    private var scale: CGFloat { width / LogoArt.bounds.width }

    var body: some View {
        ZStack {
            letter(.c, delay: 0.1)
            letter(.k, delay: 0.4)
            hat
        }
        .frame(width: width, height: LogoArt.bounds.height * scale)
        .opacity(reduceMotion && !isShown ? 0 : 1)
        .animation(reduceMotion ? .easeOut(duration: 0.4) : nil, value: isShown)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Cook King")
    }

    /// With Reduce Motion on, every part starts in its final place.
    private var isInPlace: Bool { isShown || reduceMotion }

    private func letter(_ part: LogoShape.Part, delay: Double) -> some View {
        LogoShape(part: part)
            .trim(from: 0, to: isInPlace ? 1 : 0)
            .stroke(.white, style: StrokeStyle(lineWidth: 84 * scale, lineCap: .round, lineJoin: .round))
            .animation(.easeInOut(duration: 0.55).delay(delay), value: isShown)
    }

    private var hat: some View {
        ZStack {
            solid(.crown, color: gold)
            ZStack {
                solid(.hat, color: .white)
                HatPuffs().fill(.white)
            }
            .scaleEffect(isInPlace ? 1 : 0, anchor: LogoArt.hatBase)
            .animation(.spring(response: 0.45, dampingFraction: 0.5).delay(1.2), value: isShown)
        }
        .rotationEffect(.degrees(isInPlace ? LogoArt.hatTilt : 8), anchor: LogoArt.center)
        .offset(y: isInPlace ? 0 : -500)
        .animation(.spring(response: 0.5, dampingFraction: 0.8).delay(0.8), value: isShown)
    }

    /// Filled, with a thin outline that rounds the corners.
    private func solid(_ part: LogoShape.Part, color: Color) -> some View {
        ZStack {
            LogoShape(part: part).fill(color)
            LogoShape(part: part)
                .stroke(color, style: StrokeStyle(lineWidth: 14 * scale, lineCap: .round, lineJoin: .round))
        }
    }
}

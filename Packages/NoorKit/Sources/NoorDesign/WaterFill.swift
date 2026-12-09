import SwiftUI

/// Blue water that fills a bar from its leading edge while the AI model
/// downloads. A port of the web's `water-fill` (globals.css):
///
/// - a sky-blue gradient, translucent so text on top stays readable
/// - a light ripple (a 240-pt shine band) flowing across it every 2.4 s
/// - a swaying front edge, 20 pt wide, every 1.8 s
/// - width eases over 600 ms; at least 10 % so the start is visible
///
/// Right-to-left languages fill from the right and flow the other way.
/// With Reduce Motion the water still fills, but nothing flows or sways.
public struct WaterFill: View {
    /// 0…1.
    let fraction: Double
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.layoutDirection) private var layoutDirection
    @Environment(\.colorScheme) private var colorScheme

    static let shineWidth: CGFloat = 240
    static let flowPeriod: TimeInterval = 2.4
    static let swayPeriod: TimeInterval = 1.8
    static let minimumFraction = 0.1

    public init(fraction: Double) {
        self.fraction = fraction
    }

    public var body: some View {
        GeometryReader { proxy in
            let width = proxy.size.width * max(Self.minimumFraction, min(1, fraction))
            TimelineView(.animation(minimumInterval: 1 / 30, paused: reduceMotion)) { context in
                let time = context.date.timeIntervalSinceReferenceDate
                water(time: time)
                    .frame(width: width)
                    .overlay(alignment: .trailing) { edge(time: time) }
            }
            .frame(width: proxy.size.width, height: proxy.size.height, alignment: .leading)
            .animation(.easeOut(duration: 0.6), value: fraction)
        }
        .accessibilityHidden(true)
        .allowsHitTesting(false)
    }

    private var colors: (from: Color, to: Color) {
        colorScheme == .dark
            ? (Color(red: 2 / 255, green: 132 / 255, blue: 199 / 255).opacity(0.35),
               Color(red: 14 / 255, green: 165 / 255, blue: 233 / 255).opacity(0.55))
            : (Color(red: 125 / 255, green: 211 / 255, blue: 252 / 255).opacity(0.4),
               Color(red: 56 / 255, green: 189 / 255, blue: 248 / 255).opacity(0.6))
    }

    private func water(time: TimeInterval) -> some View {
        let isRTL = layoutDirection == .rightToLeft
        // Gradient runs from the start edge to the front edge in either direction.
        let base = LinearGradient(
            colors: [colors.from, colors.to],
            startPoint: isRTL ? .trailing : .leading,
            endPoint: isRTL ? .leading : .trailing
        )
        let phase = reduceMotion ? 0 : (time / Self.flowPeriod).truncatingRemainder(dividingBy: 1)
        let shift = CGFloat(phase) * Self.shineWidth * (isRTL ? -1 : 1)
        return Rectangle()
            .fill(base)
            .overlay {
                Canvas { context, size in
                    let band = Gradient(stops: [
                        .init(color: .clear, location: 0.3),
                        .init(color: .white.opacity(0.45), location: 0.45),
                        .init(color: .clear, location: 0.6),
                    ])
                    var x = shift - Self.shineWidth
                    while x < size.width {
                        let rect = CGRect(x: x, y: 0, width: Self.shineWidth, height: size.height)
                        // 100° in CSS: a slight downward tilt across the band.
                        context.fill(
                            Path(rect),
                            with: .linearGradient(
                                band,
                                startPoint: CGPoint(x: rect.minX, y: rect.minY - size.height * 0.09),
                                endPoint: CGPoint(x: rect.maxX, y: rect.maxY + size.height * 0.09)
                            )
                        )
                        x += Self.shineWidth
                    }
                }
            }
            .clipped()
    }

    private func edge(time: TimeInterval) -> some View {
        let wave = reduceMotion ? 0 : (sin(time / Self.swayPeriod * 2 * .pi) + 1) / 2
        return Ellipse()
            .fill(colors.to)
            .frame(width: 20)
            .scaleEffect(x: 1 + 0.25 * wave, y: 1.4, anchor: .center)
            .rotationEffect(.degrees(6 * (wave - 0.5)))
            // Half the edge rides past the water's front, like the web's inset-inline-end: -10px.
            .padding(.trailing, -10)
    }
}

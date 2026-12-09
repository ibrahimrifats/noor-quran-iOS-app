import SwiftUI

/// Exact iOS port of the web's floating lavender-to-warm-peach Ramadan reminder
/// pill (`apps/web/src/components/ramadan/ramadan-home-card.tsx`), including
/// the 4 layered radial gradients, subtle organic grain/noise, `#7C5CFF -> #FF8A3D`
/// progress ring, deep `#1B1030` CTA pill, and dismiss button.
public struct RamadanFloatingPill: View {
    public let title: String
    public let subtitle: String
    public let ctaTitle: String
    public let progress: Double
    public let onTapCTA: () -> Void
    public let onDismiss: () -> Void

    private static let ink = Color(red: 0x1B / 255, green: 0x10 / 255, blue: 0x30 / 255)
    private static let mutedInk = Color(red: 0x5A / 255, green: 0x4C / 255, blue: 0x78 / 255)
    private static let baseFill = Color(red: 0xF7 / 255, green: 0xF3 / 255, blue: 0xFF / 255)
    private static let lavender = Color(red: 0xC9 / 255, green: 0xB8 / 255, blue: 0xFF / 255)
    private static let warmGold = Color(red: 0xFF / 255, green: 0xD2 / 255, blue: 0x8A / 255)
    private static let warmPeach = Color(red: 0xFF / 255, green: 0xA9 / 255, blue: 0x77 / 255)
    private static let ringStart = Color(red: 0x7C / 255, green: 0x5C / 255, blue: 0xFF / 255)
    private static let ringEnd = Color(red: 0xFF / 255, green: 0x8A / 255, blue: 0x3D / 255)

    public init(
        title: String,
        subtitle: String,
        ctaTitle: String,
        progress: Double = 0.14,
        onTapCTA: @escaping () -> Void,
        onDismiss: @escaping () -> Void
    ) {
        self.title = title
        self.subtitle = subtitle
        self.ctaTitle = ctaTitle
        self.progress = min(1, max(0, progress))
        self.onTapCTA = onTapCTA
        self.onDismiss = onDismiss
    }

    public var body: some View {
        HStack(spacing: 10) {
            // Leading progress ring + crescent moon
            ZStack {
                Circle()
                    .fill(Color.white.opacity(0.82))
                    .shadow(color: Self.ink.opacity(0.14), radius: 6, y: 2)
                Circle()
                    .stroke(Self.ink.opacity(0.10), lineWidth: 3)
                    .padding(3)
                Circle()
                    .trim(from: 0, to: max(0.08, progress))
                    .stroke(
                        LinearGradient(colors: [Self.ringStart, Self.ringEnd], startPoint: .topLeading, endPoint: .bottomTrailing),
                        style: StrokeStyle(lineWidth: 3, lineCap: .round)
                    )
                    .rotationEffect(.degrees(-90))
                    .padding(3)
                Image(systemName: "moon")
                    .font(.system(size: 17, weight: .medium))
                    .foregroundStyle(Self.ink)
            }
            .frame(width: 46, height: 46)

            // Title & subtitle
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(Self.ink)
                    .lineLimit(1)
                Text(subtitle)
                    .font(.system(size: 12.5))
                    .foregroundStyle(Self.mutedInk)
                    .lineLimit(1)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            // Dark plum CTA pill
            Button(action: onTapCTA) {
                Text(ctaTitle)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 16)
                    .frame(height: 38)
                    .background(Self.ink, in: Capsule())
                    .shadow(color: Self.ink.opacity(0.28), radius: 8, y: 3)
            }
            .buttonStyle(.plain)

            // Frosted dismiss button
            Button(action: onDismiss) {
                Image(systemName: "xmark")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(Self.ink)
                    .frame(width: 30, height: 30)
                    .background(Color.white.opacity(0.62), in: Circle())
            }
            .buttonStyle(.plain)
        }
        .padding(.leading, 8)
        .padding(.trailing, 10)
        .padding(.vertical, 8)
        .background {
            ZStack {
                Self.baseFill
                RadialGradient(
                    colors: [Self.lavender, Self.lavender.opacity(0)],
                    center: .topLeading,
                    startRadius: 4,
                    endRadius: 175
                )
                RadialGradient(
                    colors: [.white, .white.opacity(0)],
                    center: UnitPoint(x: 0.52, y: 0.9),
                    startRadius: 8,
                    endRadius: 150
                )
                RadialGradient(
                    colors: [Self.warmGold, Self.warmGold.opacity(0)],
                    center: .topTrailing,
                    startRadius: 4,
                    endRadius: 160
                )
                RadialGradient(
                    colors: [Self.warmPeach, Self.warmPeach.opacity(0)],
                    center: .bottomTrailing,
                    startRadius: 4,
                    endRadius: 140
                )
                FineNoiseOverlay()
                    .opacity(0.035)
                    .allowsHitTesting(false)
            }
            .clipShape(Capsule())
        }
        .overlay(
            Capsule()
                .strokeBorder(Color.white.opacity(0.82), lineWidth: 1.2)
        )
        .shadow(color: Self.ink.opacity(0.14), radius: 14, y: 6)
    }
}

/// Subtle deterministic grain texture matching the frosted pastel web pill.
private struct FineNoiseOverlay: View {
    var body: some View {
        Canvas { context, size in
            var seed: UInt64 = 0x5EED_CAFE
            let step: CGFloat = 3
            var y: CGFloat = 0
            while y < size.height {
                var x: CGFloat = 0
                while x < size.width {
                    seed = seed &* 6364136223846793005 &+ 1442695040888963407
                    let bright = (seed >> 63) == 1
                    context.fill(
                        Path(CGRect(x: x, y: y, width: 1.5, height: 1.5)),
                        with: .color(bright ? .white : .black)
                    )
                    x += step
                }
                y += step
            }
        }
    }
}

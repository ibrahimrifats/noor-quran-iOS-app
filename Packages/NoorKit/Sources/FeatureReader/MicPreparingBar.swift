import NoorDesign
import NoorI18n
import NoorModel
import SwiftUI

/// The dock while the AI model gets ready, as on the web's mic dock:
///
/// - downloading (`progress` not nil): blue water fills the whole dock along
///   the `SetupProgress` curve; a tip rotates every 4 s over
///   "One-time setup, then it works offline · 42 %"
/// - opening a model already on the device (`progress` nil): the dock keeps
///   its usual text, and says "Getting AI ready…" only if it takes over 1.2 s
struct MicPreparingBar: View {
    let mode: ReaderMode
    let progress: Double?
    /// The dock's own padding, so the water reaches its rounded edges.
    var dockInsets = EdgeInsets(top: 10, leading: 12, bottom: 10, trailing: 12)

    @State private var tracker = SetupProgressTracker()
    @State private var appearedAt = Date()

    static let tipInterval: TimeInterval = 4
    static let slowOpen: TimeInterval = 1.2
    private static let tips: [L10nKey] = [.micPreparingTips0, .micPreparingTips1, .micPreparingTips2]

    var body: some View {
        TimelineView(.periodic(from: appearedAt, by: 0.2)) { context in
            let now = context.date
            if let progress {
                downloading(percent: tracker.percent(real: progress, now: now), now: now)
            } else {
                opening(isSlow: now.timeIntervalSince(appearedAt) > Self.slowOpen)
            }
        }
    }

    private func downloading(percent: Int, now: Date) -> some View {
        let tip = Int(now.timeIntervalSince(appearedAt) / Self.tipInterval) % Self.tips.count
        return HStack(spacing: 12) {
            ProgressView()
                .tint(NoorTheme.text)
                .frame(width: 42, height: 42)
            VStack(alignment: .leading, spacing: 2) {
                Text(L10n.text(Self.tips[tip]))
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(NoorTheme.text)
                    .contentTransition(.opacity)
                    .animation(.easeInOut(duration: 0.3), value: tip)
                Text(L10n.text(.micPreparingDownloading, String(percent)))
                    .font(.caption)
                    .foregroundStyle(NoorTheme.muted)
                    .monospacedDigit()
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .frame(minHeight: 46)
        .background {
            WaterFill(fraction: Double(percent) / 100)
                .padding(EdgeInsets(
                    top: -dockInsets.top, leading: -dockInsets.leading,
                    bottom: -dockInsets.bottom, trailing: -dockInsets.trailing
                ))
                .clipShape(Capsule())
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(L10n.text(.micPreparingProgress))
        .accessibilityValue("\(percent)%")
    }

    private func opening(isSlow: Bool) -> some View {
        HStack(spacing: 12) {
            Group {
                if isSlow {
                    ProgressView().tint(NoorTheme.text)
                } else {
                    Image(systemName: "waveform")
                        .font(.system(size: 18, weight: .medium))
                        .foregroundStyle(NoorTheme.text)
                }
            }
            .frame(width: 42, height: 42)
            .background(NoorTheme.surfaceSecondary, in: Circle())

            VStack(alignment: .leading, spacing: 2) {
                Text(isSlow ? L10n.text(.micPreparing) : modeTitle)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(NoorTheme.text)
                Text(mode == .memorize ? L10n.text(.readerHintsMemorize) : L10n.text(.readerHintsAi))
                    .font(.caption)
                    .foregroundStyle(NoorTheme.muted)
                    .lineLimit(1)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .frame(minHeight: 46)
    }

    private var modeTitle: String {
        mode == .memorize ? L10n.text(.readerModesMemorize) : L10n.text(.readerModesAi)
    }
}

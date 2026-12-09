import NoorDesign
import NoorI18n
import NoorModel
import SwiftUI
#if canImport(UIKit)
import UIKit
#endif

/// Floating Apple-HIG dock at the bottom of the Reader in Read with AI and Memorize modes.
struct MicDockView: View {
    let mode: ReaderMode
    let controller: PracticeController
    let surahNumber: Int
    let ayahNumbers: [Int]
    let allRevealed: Bool
    let onToggleRevealAll: () -> Void

    var body: some View {
        VStack(spacing: 6) {
            if !controller.heardText.isEmpty {
                Text(controller.heardText)
                    .font(QuranTypography.arabic(.uthmani, size: 20))
                    .foregroundStyle(NoorTheme.text)
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
                    .padding(.horizontal, 12)
            }

            switch controller.phase {
            case .idle:
                idleBar
            case let .preparing(progress):
                HStack(spacing: 12) {
                    ProgressView(value: progress)
                        .tint(NoorTheme.accent)
                    Text(L10n.text(.micPreparing))
                        .font(.caption.weight(.medium))
                        .foregroundStyle(NoorTheme.muted)
                }
                .padding(.horizontal, 8)
            case .listening:
                listeningBar
            case .ended:
                endedBar
            case .permissionDenied:
                deniedBar
            case .failed:
                failedBar
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .background(NoorTheme.cardBackground, in: Capsule())
        .overlay(
            Capsule()
                .strokeBorder(NoorTheme.line.opacity(0.8), lineWidth: 0.8)
        )
        .shadow(color: .black.opacity(0.10), radius: 16, y: 6)
        .padding(.horizontal, 16)
        .padding(.bottom, 8)
    }

    private var idleBar: some View {
        HStack(spacing: 12) {
            Image(systemName: "waveform")
                .font(.system(size: 18, weight: .medium))
                .foregroundStyle(NoorTheme.text)
                .frame(width: 42, height: 42)
                .background(NoorTheme.surfaceSecondary, in: Circle())

            VStack(alignment: .leading, spacing: 2) {
                Text(mode == .memorize ? L10n.text(.readerModesMemorize) : L10n.text(.readerModesAi))
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(NoorTheme.text)
                Text(mode == .memorize ? L10n.text(.readerHintsMemorize) : L10n.text(.readerHintsAi))
                    .font(.caption)
                    .foregroundStyle(NoorTheme.muted)
                    .lineLimit(1)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            if mode == .memorize {
                Button(action: onToggleRevealAll) {
                    Image(systemName: allRevealed ? "eye.slash" : "eye")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(NoorTheme.text)
                        .frame(width: 36, height: 36)
                        .background(NoorTheme.surfaceSecondary, in: Circle())
                }
                .buttonStyle(.plain)
            } else {
                Button {
                    controller.reset()
                } label: {
                    Image(systemName: "arrow.counterclockwise")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(NoorTheme.text)
                        .frame(width: 36, height: 36)
                        .background(NoorTheme.surfaceSecondary, in: Circle())
                }
                .buttonStyle(.plain)
            }

            Button {
                Task { await controller.start(surah: surahNumber, ayahNumbers: ayahNumbers) }
            } label: {
                Image(systemName: "mic")
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(NoorTheme.cardBackground)
                    .frame(width: 46, height: 46)
                    .background(NoorTheme.text, in: Circle())
            }
            .buttonStyle(.plain)
        }
    }

    private var listeningBar: some View {
        HStack(spacing: 12) {
            HStack(spacing: 8) {
                Circle()
                    .fill(.red)
                    .frame(width: 10, height: 10)
                VStack(alignment: .leading, spacing: 2) {
                    Text(L10n.text(.micListening))
                        .font(.subheadline.weight(.semibold))
                    Text(L10n.text(.micListeningSub))
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            }
            Spacer()
            Button(role: .destructive) {
                controller.stop()
            } label: {
                Label(L10n.text(.micStop), systemImage: "stop.fill")
                    .font(.subheadline.weight(.semibold))
            }
            .buttonStyle(.borderedProminent)
        }
    }

    private var endedBar: some View {
        HStack(spacing: 12) {
            Label(L10n.text(.micFinished), systemImage: "checkmark.circle.fill")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(NoorTheme.accent)
            Spacer()
            Button {
                controller.reset()
            } label: {
                Text(L10n.text(.micStartOver))
                    .font(.subheadline.weight(.semibold))
            }
            .buttonStyle(.borderedProminent)
            .tint(NoorTheme.accent)
        }
    }

    private var deniedBar: some View {
        VStack(alignment: .leading, spacing: 6) {
            Label(L10n.text(.micDeniedTitle), systemImage: "mic.slash.fill")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.red)
            Text(L10n.text(.micDeniedBody))
                .font(.caption)
                .foregroundStyle(.secondary)
            HStack {
                #if canImport(UIKit)
                Button(L10n.text(.micDeniedRetry)) {
                    if let url = URL(string: UIApplication.openSettingsURLString) {
                        UIApplication.shared.open(url)
                    }
                }
                .buttonStyle(.borderedProminent)
                .tint(NoorTheme.accent)
                #endif
                Button(L10n.text(.micDeniedClose)) {
                    controller.reset()
                }
                .buttonStyle(.bordered)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var failedBar: some View {
        HStack {
            Label(L10n.text(.micFailed), systemImage: "exclamationmark.triangle.fill")
                .font(.subheadline)
                .foregroundStyle(.orange)
            Spacer()
            Button(L10n.text(.micRetry)) {
                controller.reset()
            }
            .buttonStyle(.bordered)
        }
    }
}

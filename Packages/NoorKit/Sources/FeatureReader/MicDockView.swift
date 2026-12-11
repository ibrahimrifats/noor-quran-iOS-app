import NoorDesign
import NoorI18n
import NoorModel
import NoorRecitation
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
    let showUnvalidatedChecks: Bool
    let hasNextAyah: Bool
    let onToggleRevealAll: () -> Void
    let onSeeDetails: (() -> Void)?
    let onNextAyah: (() -> Void)?

    init(
        mode: ReaderMode,
        controller: PracticeController,
        surahNumber: Int,
        ayahNumbers: [Int],
        allRevealed: Bool,
        showUnvalidatedChecks: Bool = false,
        hasNextAyah: Bool = false,
        onToggleRevealAll: @escaping () -> Void,
        onSeeDetails: (() -> Void)? = nil,
        onNextAyah: (() -> Void)? = nil
    ) {
        self.mode = mode
        self.controller = controller
        self.surahNumber = surahNumber
        self.ayahNumbers = ayahNumbers
        self.allRevealed = allRevealed
        self.showUnvalidatedChecks = showUnvalidatedChecks
        self.hasNextAyah = hasNextAyah
        self.onToggleRevealAll = onToggleRevealAll
        self.onSeeDetails = onSeeDetails
        self.onNextAyah = onNextAyah
    }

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
                MicPreparingBar(mode: mode, progress: progress)
            case .listening:
                listeningBar
            case .checking:
                checkingBar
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

    private var checksEnabledInCurrentMode: Bool {
        mode == .ai && showUnvalidatedChecks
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
                Text(idleHintText)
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
                .accessibilityLabel(L10n.text(.micStartOver))
            }

            Button {
                Task {
                    await controller.start(
                        surah: surahNumber,
                        ayahNumbers: ayahNumbers,
                        mode: mode,
                        showUnvalidatedChecks: checksEnabledInCurrentMode
                    )
                }
            } label: {
                Image(systemName: "mic")
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(NoorTheme.cardBackground)
                    .frame(width: 46, height: 46)
                    .background(NoorTheme.text, in: Circle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(L10n.text(.micStart))
        }
    }

    private var idleHintText: String {
        if mode == .memorize {
            return L10n.text(.readerHintsMemorize)
        }
        return checksEnabledInCurrentMode
            ? L10n.text(.tajweedChecksFocusHint)
            : L10n.text(.readerHintsAi)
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

    private var checkingBar: some View {
        HStack(spacing: 12) {
            ProgressView()
            Text(L10n.text(.tajweedChecksChecking))
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(NoorTheme.text)
            Spacer()
            Button {
                controller.reset()
            } label: {
                Text(L10n.text(.micDeniedClose))
                    .font(.subheadline)
            }
            .buttonStyle(.bordered)
            .accessibilityLabel(L10n.text(.micDeniedClose))
        }
    }

    private var endedBar: some View {
        HStack(spacing: 10) {
            if checksEnabledInCurrentMode {
                if !controller.checks.isEmpty, let onSeeDetails {
                    Button(action: onSeeDetails) {
                        Text(L10n.text(.tajweedChecksSeeDetails, controller.checks.count))
                            .font(.subheadline.weight(.semibold))
                    }
                    .buttonStyle(.bordered)
                    .tint(NoorTheme.accent)
                    .accessibilityLabel(L10n.text(.tajweedChecksSeeDetails, controller.checks.count))
                } else if controller.didReceiveChecks {
                    Label(L10n.text(.tajweedChecksNothingFlagged), systemImage: "checkmark.circle.fill")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(NoorTheme.accent)
                        .lineLimit(2)
                } else {
                    Label(L10n.text(.micFinished), systemImage: "checkmark.circle.fill")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(NoorTheme.accent)
                }
                Spacer(minLength: 4)
                if hasNextAyah, let onNextAyah {
                    Button(action: onNextAyah) {
                        Text(L10n.text(.tajweedChecksNextAyah))
                            .font(.subheadline.weight(.semibold))
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(NoorTheme.accent)
                    .accessibilityLabel(L10n.text(.tajweedChecksNextAyah))
                } else {
                    Button {
                        controller.reset()
                    } label: {
                        Text(L10n.text(.micStartOver))
                            .font(.subheadline.weight(.semibold))
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(NoorTheme.accent)
                }
            } else {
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

#Preview("Idle (checks on)") {
    MicDockView(
        mode: .ai,
        controller: PracticeController(engine: MockPronunciationEngine()),
        surahNumber: 1,
        ayahNumbers: [1],
        allRevealed: false,
        showUnvalidatedChecks: true,
        hasNextAyah: true,
        onToggleRevealAll: {}
    )
}

import NoorDesign
import NoorI18n
import SwiftUI

/// The frame every question screen shares: back button, 11-part progress bar,
/// optional Skip, title and subtitle, scrolling content, and a bottom bar that
/// fades the content out under it (the design's white gradient).
struct OnboardingStepScaffold<Content: View, Footer: View>: View {
    let step: OnboardingStep
    let title: String
    var subtitle: String?
    var centered = false
    var onBack: (() -> Void)?
    var onSkip: (() -> Void)?
    @ViewBuilder let content: Content
    @ViewBuilder let footer: Footer

    var body: some View {
        VStack(spacing: 0) {
            header
                .padding(.top, 12)
                .padding(.horizontal, 20)
            VStack(alignment: centered ? .center : .leading, spacing: 8) {
                Text(title)
                    .font(.system(size: 28, weight: .heavy))
                    .tracking(-0.7)
                    .foregroundStyle(OnboardingTheme.ink)
                    .accessibilityAddTraits(.isHeader)
                if let subtitle {
                    Text(subtitle)
                        .font(.system(size: 15, weight: .medium))
                        .foregroundStyle(OnboardingTheme.secondary)
                        .lineSpacing(3)
                }
            }
            .multilineTextAlignment(centered ? .center : .leading)
            .frame(maxWidth: .infinity, alignment: centered ? .center : .leading)
            .fixedSize(horizontal: false, vertical: true)
            .padding(.top, 26)
            .padding(.horizontal, 24)

            ScrollView {
                content
                    .padding(.horizontal, 24)
                    .padding(.top, 20)
                    .padding(.bottom, 24)
            }
            .scrollDismissesKeyboard(.interactively)

            VStack(spacing: 6) { footer }
                .padding(.horizontal, 24)
                .padding(.top, 14)
                .padding(.bottom, 12)
                .background(
                    LinearGradient(
                        stops: [.init(color: OnboardingTheme.background.opacity(0), location: 0),
                                .init(color: OnboardingTheme.background, location: 0.22)],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                    .padding(.top, -24)
                )
        }
    }

    private var header: some View {
        HStack(spacing: 14) {
            if let onBack {
                Button(action: onBack) {
                    Image(systemName: "chevron.backward")
                        .font(.system(size: 17, weight: .bold))
                        .foregroundStyle(OnboardingTheme.ink)
                        .frame(width: 44, height: 44)
                        .background(OnboardingTheme.surface, in: Circle())
                }
                .accessibilityLabel(L10n.text(.onboardingBack))
            } else {
                Color.clear.frame(width: 44, height: 44)
            }
            if let index = step.progressIndex {
                OnboardingProgressBar(current: index, total: OnboardingStep.progressCount)
            }
            if let onSkip {
                Button(L10n.text(.onboardingSkip), action: onSkip)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(OnboardingTheme.secondary)
                    .frame(minWidth: 44, minHeight: 44, alignment: .trailing)
            } else {
                Color.clear.frame(width: 44, height: 44)
            }
        }
    }
}

struct OnboardingProgressBar: View {
    let current: Int
    let total: Int

    var body: some View {
        HStack(spacing: 4) {
            ForEach(1...total, id: \.self) { index in
                Capsule()
                    .fill(index <= current ? AnyShapeStyle(OnboardingTheme.brandGradient) : AnyShapeStyle(OnboardingTheme.track))
                    .frame(height: 4)
            }
        }
        .animation(.easeOut(duration: 0.3), value: current)
        .accessibilityElement()
        .accessibilityLabel(L10n.text(.onboardingProgress, String(current), String(total)))
    }
}

/// A tappable card row: icon tile, title, optional body, and a radio or checkbox.
struct OnboardingChoiceRow<Icon: View>: View {
    let title: String
    var detail: String?
    let isSelected: Bool
    var isMultiple = false
    let action: () -> Void
    @ViewBuilder let icon: Icon

    var body: some View {
        Button(action: action) {
            HStack(spacing: 14) {
                icon
                    .frame(width: 42, height: 42)
                    .background(isSelected ? OnboardingTheme.background : OnboardingTheme.surface,
                                in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                VStack(alignment: .leading, spacing: 3) {
                    Text(title)
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(OnboardingTheme.ink)
                    if let detail {
                        Text(detail)
                            .font(.system(size: 13, weight: .medium))
                            .foregroundStyle(OnboardingTheme.secondary)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .multilineTextAlignment(.leading)
                OnboardingSelectionMark(isSelected: isSelected, isSquare: isMultiple)
            }
            .padding(14)
            .background(isSelected ? OnboardingTheme.selectedFill : OnboardingTheme.background,
                        in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .strokeBorder(isSelected ? OnboardingTheme.selectedBorder : OnboardingTheme.hairline,
                                  lineWidth: isSelected ? 2 : 1)
            )
            .contentShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
        .animation(.easeOut(duration: 0.15), value: isSelected)
    }
}

/// A plain list row with a hairline under it (language and country lists).
struct OnboardingListRow<Leading: View>: View {
    let title: String
    var detail: String?
    let isSelected: Bool
    var showsDivider = true
    let action: () -> Void
    @ViewBuilder let leading: Leading

    var body: some View {
        Button(action: action) {
            HStack(spacing: 14) {
                leading
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(OnboardingTheme.ink)
                    if let detail {
                        Text(detail)
                            .font(.system(size: 13, weight: .medium))
                            .foregroundStyle(OnboardingTheme.secondary)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                OnboardingSelectionMark(isSelected: isSelected, isSquare: false)
            }
            .padding(.vertical, 12)
            .padding(.horizontal, 4)
            .overlay(alignment: .bottom) {
                if showsDivider {
                    OnboardingTheme.hairline.frame(height: 1)
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

struct OnboardingSelectionMark: View {
    let isSelected: Bool
    let isSquare: Bool

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: isSquare ? 7 : 12, style: .continuous)
        ZStack {
            if isSelected {
                shape.fill(OnboardingTheme.primary)
                Image(systemName: "checkmark")
                    .font(.system(size: 12, weight: .black))
                    .foregroundStyle(OnboardingTheme.onPrimary)
            } else {
                shape.strokeBorder(OnboardingTheme.ring, lineWidth: 1.5)
            }
        }
        .frame(width: 24, height: 24)
        .accessibilityHidden(true)
    }
}

/// The grey note with an info icon under several steps.
struct OnboardingNote: View {
    var systemImage = "info.circle"
    let text: Text

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: systemImage)
                .foregroundStyle(OnboardingTheme.accent)
            text
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(OnboardingTheme.noteText)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.vertical, 12)
        .padding(.horizontal, 14)
        .background(OnboardingTheme.surface, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }
}

/// Small uppercase label above a list section ("ALL COUNTRIES").
struct OnboardingSectionLabel: View {
    let text: String

    var body: some View {
        Text(text.uppercased())
            .font(.system(size: 12, weight: .bold))
            .tracking(0.7)
            .foregroundStyle(OnboardingTheme.secondary)
            .padding(.top, 18)
            .padding(.horizontal, 4)
            .padding(.bottom, 4)
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityAddTraits(.isHeader)
    }
}

/// A rounded card holding switch rows separated by hairlines.
struct OnboardingCard<Content: View>: View {
    @ViewBuilder let content: Content

    var body: some View {
        VStack(spacing: 0) { content }
            .padding(.horizontal, 16)
            .padding(.vertical, 4)
            .overlay(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .strokeBorder(OnboardingTheme.hairline, lineWidth: 1)
            )
    }
}

struct OnboardingToggleRow: View {
    let title: String
    var detail: String?
    @Binding var isOn: Bool
    var showsDivider = false

    var body: some View {
        Toggle(isOn: $isOn) {
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(OnboardingTheme.ink)
                if let detail {
                    Text(detail)
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(OnboardingTheme.secondary)
                }
            }
        }
        .tint(OnboardingTheme.selectedBorder)
        .padding(.vertical, 10)
        .overlay(alignment: .bottom) {
            if showsDivider { OnboardingTheme.hairline.frame(height: 1) }
        }
    }
}

/// A square tile with a tinted SF Symbol (welcome, mic and model screens).
struct OnboardingIconTile: View {
    let systemImage: String
    var size: CGFloat = 44

    var body: some View {
        Image(systemName: systemImage)
            .font(.system(size: size * 0.42, weight: .semibold))
            .foregroundStyle(OnboardingTheme.accent)
            .frame(width: size, height: size)
            .background(OnboardingTheme.selectedFill, in: RoundedRectangle(cornerRadius: size * 0.31, style: .continuous))
            .accessibilityHidden(true)
    }
}

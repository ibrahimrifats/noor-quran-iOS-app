import NoorDesign
import NoorI18n
import SwiftUI

/// Screen 10: explains AI practice. It does not ask for the microphone: iOS
/// asks the first time the reader practises (INVARIANTS #4).
struct MicStepView: View {
    @Bindable var model: OnboardingViewModel
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var pulse = false

    var body: some View {
        OnboardingStepScaffold(
            step: .mic,
            title: L10n.text(.onboardingMicTitle),
            subtitle: L10n.text(.onboardingMicSubtitle),
            centered: true,
            onBack: { model.goBack() }
        ) {
            VStack(spacing: 0) {
                ZStack {
                    Circle()
                        .fill(OnboardingTheme.glow(strong: false))
                        .frame(width: 220, height: 220)
                    Circle()
                        .strokeBorder(OnboardingTheme.selectedBorder.opacity(0.25), lineWidth: 1)
                        .frame(width: 160, height: 160)
                        .scaleEffect(pulse ? 1.08 : 1)
                        .opacity(pulse ? 0.4 : 1)
                    Image(systemName: "mic.fill")
                        .font(.system(size: 38, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(width: 104, height: 104)
                        .background(OnboardingTheme.brandGradient, in: Circle())
                        .background(Circle().fill(OnboardingTheme.brandColors[0].opacity(0.12)).padding(-10))
                }
                .frame(height: 230)
                .accessibilityHidden(true)
                .onAppear {
                    guard !reduceMotion else { return }
                    withAnimation(.easeInOut(duration: 1.6).repeatForever(autoreverses: true)) { pulse = true }
                }

                VStack(spacing: 0) {
                    fact("iphone", .onboardingMicOnDevice, divider: false)
                    fact("lock.shield", .onboardingMicPrivate, divider: true)
                    fact("wifi.slash", .onboardingMicOffline, divider: true)
                }
                .padding(.horizontal, 4)

                OnboardingNote(systemImage: "mic", text: Text(L10n.text(.onboardingMicWhenAsked)))
                    .padding(.top, 12)
            }
        } footer: {
            Button(L10n.text(.onboardingContinue), action: { model.goNext() })
                .buttonStyle(OnboardingPrimaryButtonStyle())
        }
    }

    private func fact(_ symbol: String, _ key: L10nKey, divider: Bool) -> some View {
        HStack(spacing: 12) {
            OnboardingIconTile(systemImage: symbol, size: 34)
            Text(L10n.text(key))
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(OnboardingTheme.ink)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.vertical, 12)
        .overlay(alignment: .top) {
            if divider { OnboardingTheme.hairline.frame(height: 1) }
        }
    }
}

/// Screen 11: what the recitation AI is. Nothing downloads here: the model
/// downloads the first time the reader practises, with the water-fill bar.
struct ModelStepView: View {
    @Bindable var model: OnboardingViewModel

    var body: some View {
        OnboardingStepScaffold(
            step: .model,
            title: L10n.text(.onboardingModelTitle),
            subtitle: L10n.text(.onboardingModelSubtitle),
            onBack: { model.goBack() }
        ) {
            VStack(spacing: 12) {
                VStack(spacing: 16) {
                    HStack(spacing: 14) {
                        Image(systemName: "waveform")
                            .font(.system(size: 22, weight: .semibold))
                            .foregroundStyle(.white)
                            .frame(width: 52, height: 52)
                            .background(OnboardingTheme.brandGradient, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                            .accessibilityHidden(true)
                        VStack(alignment: .leading, spacing: 3) {
                            Text(L10n.text(.onboardingModelName))
                                .font(.system(size: 16, weight: .bold))
                                .foregroundStyle(OnboardingTheme.ink)
                            Text(L10n.text(.onboardingModelBy))
                                .font(.system(size: 13, weight: .medium))
                                .foregroundStyle(OnboardingTheme.secondary)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        Text(L10n.text(.onboardingModelSize))
                            .font(.system(size: 13, weight: .bold))
                            .foregroundStyle(OnboardingTheme.ink)
                            .padding(.vertical, 6)
                            .padding(.horizontal, 10)
                            .background(OnboardingTheme.surface, in: Capsule())
                    }
                    HStack(spacing: 8) {
                        feature("arrow.down.circle", .onboardingModelOneTime)
                        feature("wifi.slash", .onboardingModelOffline)
                        feature("lock", .onboardingModelPrivate)
                    }
                }
                .padding(18)
                .overlay(
                    RoundedRectangle(cornerRadius: 22, style: .continuous)
                        .strokeBorder(OnboardingTheme.hairline, lineWidth: 1)
                )

                OnboardingNote(systemImage: "info.circle", text: Text(L10n.text(.onboardingModelWhen)))
            }
        } footer: {
            Button(L10n.text(.onboardingContinue), action: { model.goNext() })
                .buttonStyle(OnboardingPrimaryButtonStyle())
        }
    }

    private func feature(_ symbol: String, _ key: L10nKey) -> some View {
        VStack(spacing: 7) {
            Image(systemName: symbol)
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(OnboardingTheme.accent)
                .accessibilityHidden(true)
            Text(L10n.text(key))
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(OnboardingTheme.ink)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity, minHeight: 70)
        .padding(.vertical, 12)
        .padding(.horizontal, 8)
        .background(OnboardingTheme.surface, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }
}

/// Screen 12: optional account. Skipped when the reader is already signed in.
struct SyncStepView: View {
    @Bindable var model: OnboardingViewModel

    var body: some View {
        OnboardingStepScaffold(
            step: .sync,
            title: L10n.text(.onboardingSyncTitle),
            subtitle: L10n.text(.onboardingSyncSubtitle),
            onBack: { model.goBack() }
        ) {
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 18) {
                    device("iphone")
                    device("arrow.triangle.2.circlepath")
                    device("laptopcomputer")
                }
                .frame(maxWidth: .infinity, minHeight: 150)
                .background(OnboardingTheme.pastelCard, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
                .accessibilityHidden(true)

                point(.onboardingSyncPoint1)
                point(.onboardingSyncPoint2)

                if let error = model.signInError {
                    Text(error)
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(NoorTheme.bad)
                }
            }
        } footer: {
            Button {
                Task { await model.signInWithApple() }
            } label: {
                Label(L10n.text(.onboardingSyncApple), systemImage: "apple.logo")
            }
            .buttonStyle(AppleSignInButtonStyle())
            Button {
                Task { await model.signInWithGoogle() }
            } label: {
                HStack(spacing: 10) {
                    Text("G")
                        .font(.system(size: 19, weight: .heavy))
                        .foregroundStyle(Color(red: 0x42 / 255, green: 0x85 / 255, blue: 0xF4 / 255))
                        .accessibilityHidden(true)
                    Text(L10n.text(.onboardingSyncGoogle))
                }
            }
            .buttonStyle(OnboardingOutlineButtonStyle())
            .padding(.top, 4)
            Button(L10n.text(.onboardingSyncWithout), action: { model.goNext() })
                .buttonStyle(OnboardingTextButtonStyle())
        }
        .disabled(model.isSigningIn)
        .overlay {
            if model.isSigningIn {
                ProgressView().controlSize(.large)
            }
        }
    }

    private func device(_ symbol: String) -> some View {
        Image(systemName: symbol)
            .font(.system(size: 24, weight: .semibold))
            .foregroundStyle(OnboardingTheme.accent)
            .frame(width: 58, height: 58)
            .background(OnboardingTheme.background.opacity(0.85), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            .shadow(color: Color.black.opacity(0.08), radius: 10, y: 8)
    }

    private func point(_ key: L10nKey) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: "checkmark.circle.fill")
                .foregroundStyle(OnboardingTheme.accent)
                .accessibilityHidden(true)
            Text(L10n.text(key))
                .font(.system(size: 14.5, weight: .medium))
                .foregroundStyle(OnboardingTheme.noteText)
        }
        .padding(.vertical, 6)
    }
}

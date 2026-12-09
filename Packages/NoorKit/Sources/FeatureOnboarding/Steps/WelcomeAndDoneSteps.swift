import NoorDesign
import NoorI18n
import NoorModel
import SwiftUI

/// Screen 1: logo, tagline, three promises, "Get started" and the legal line.
struct WelcomeStepView: View {
    let onStart: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            Spacer(minLength: 40)
            VStack(spacing: 0) {
                Image("NoorLogo", bundle: .main)
                    .resizable()
                    .scaledToFit()
                    .frame(width: 104, height: 104)
                    .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
                    .shadow(color: Color(red: 0.07, green: 0.7, blue: 0.75).opacity(0.35), radius: 20, y: 18)
                    .accessibilityHidden(true)
                Text(L10n.text(.brandName))
                    .font(.system(size: 40, weight: .heavy))
                    .tracking(-1.2)
                    .foregroundStyle(OnboardingTheme.ink)
                    .padding(.top, 26)
                    .accessibilityAddTraits(.isHeader)
                Text(L10n.text(.brandTagline))
                    .font(.system(size: 22, weight: .regular, design: .serif).italic())
                    .foregroundStyle(OnboardingTheme.accent)
                    .multilineTextAlignment(.center)
                    .padding(.top, 10)
            }
            .padding(.horizontal, 24)

            VStack(alignment: .leading, spacing: 20) {
                promise("mic", .onboardingWelcomeAiTitle, .onboardingWelcomeAiBody)
                promise("globe", .onboardingWelcomeTranslationsTitle, .onboardingWelcomeTranslationsBody)
                promise("checkmark.shield", .onboardingWelcomePrivateTitle, .onboardingWelcomePrivateBody)
            }
            .padding(.horizontal, 32)
            .padding(.top, 56)

            Spacer(minLength: 24)

            VStack(spacing: 14) {
                Button(L10n.text(.onboardingWelcomeStart), action: onStart)
                    .buttonStyle(OnboardingPrimaryButtonStyle())
                // Markdown links: Terms and Privacy open in the browser.
                Text(LocalizedStringKey(L10n.text(.onboardingWelcomeLegal)))
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(OnboardingTheme.secondary)
                    .tint(OnboardingTheme.ink)
                    .multilineTextAlignment(.center)
            }
            .padding(.horizontal, 24)
            .padding(.bottom, 12)
        }
    }

    private func promise(_ symbol: String, _ title: L10nKey, _ detail: L10nKey) -> some View {
        HStack(spacing: 14) {
            OnboardingIconTile(systemImage: symbol)
            VStack(alignment: .leading, spacing: 2) {
                Text(L10n.text(title))
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(OnboardingTheme.ink)
                Text(L10n.text(detail))
                    .font(.system(size: 13.5, weight: .medium))
                    .foregroundStyle(OnboardingTheme.secondary)
            }
        }
        .accessibilityElement(children: .combine)
    }
}

/// Screen 13: a summary of the choices and the two ways in.
struct DoneStepView: View {
    @Bindable var model: OnboardingViewModel

    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(spacing: 0) {
                    Image(systemName: "checkmark")
                        .font(.system(size: 38, weight: .bold))
                        .foregroundStyle(.white)
                        .frame(width: 92, height: 92)
                        .background(OnboardingTheme.brandGradient, in: Circle())
                        .background(Circle().fill(OnboardingTheme.brandColors[0].opacity(0.14)).padding(-10))
                        .shadow(color: Color(red: 0.07, green: 0.7, blue: 0.75).opacity(0.4), radius: 18, y: 16)
                        .padding(.top, 60)
                        .accessibilityHidden(true)
                    Text(L10n.text(.onboardingDoneTitle))
                        .font(.system(size: 30, weight: .heavy))
                        .tracking(-0.75)
                        .foregroundStyle(OnboardingTheme.ink)
                        .padding(.top, 28)
                        .accessibilityAddTraits(.isHeader)
                    Text(L10n.text(.onboardingDoneSubtitle))
                        .font(.system(size: 15, weight: .medium))
                        .foregroundStyle(OnboardingTheme.secondary)
                        .multilineTextAlignment(.center)
                        .padding(.top, 10)

                    summary
                        .padding(.top, 26)
                }
                .padding(.horizontal, 24)
            }

            VStack(spacing: 6) {
                Button {
                    Task { await model.finish(.readFatihah) }
                } label: {
                    Label(L10n.text(.onboardingDoneStart), systemImage: "book")
                }
                .buttonStyle(OnboardingPrimaryButtonStyle())
                Button(L10n.text(.onboardingDoneHome)) {
                    Task { await model.finish(.home) }
                }
                .buttonStyle(OnboardingTextButtonStyle())
            }
            .disabled(model.isFinishing)
            .padding(.horizontal, 24)
            .padding(.bottom, 12)
        }
    }

    private var summary: some View {
        VStack(spacing: 0) {
            row(.onboardingDoneLanguage, languageName, first: true)
            if !model.translationLabel.isEmpty {
                row(.onboardingDoneTranslation, OnboardingFlow.translationName(model.answers.translationId ?? ""))
            }
            row(.onboardingDoneScript, model.answers.script == .indopak
                ? L10n.text(.onboardingStyleIndopak) : L10n.text(.onboardingStyleUthmani))
            row(.onboardingDoneGoal, goalText)
            if !focusText.isEmpty {
                row(.onboardingDoneFocus, focusText)
            }
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 4)
        .overlay(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .strokeBorder(OnboardingTheme.hairline, lineWidth: 1)
        )
    }

    private func row(_ label: L10nKey, _ value: String, first: Bool = false) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 12) {
            Text(L10n.text(label))
                .font(.system(size: 14.5, weight: .medium))
                .foregroundStyle(OnboardingTheme.secondary)
            Spacer(minLength: 8)
            Text(value)
                .font(.system(size: 14.5, weight: .semibold))
                .foregroundStyle(OnboardingTheme.ink)
                .multilineTextAlignment(.trailing)
        }
        .padding(.vertical, 13)
        .overlay(alignment: .top) {
            if !first { OnboardingTheme.hairline.frame(height: 1) }
        }
        .accessibilityElement(children: .combine)
    }

    private var languageName: String {
        model.languages.first { $0.code == model.answers.language }?.nativeName ?? model.answers.language
    }

    private var goalText: String {
        let minutes = String(model.answers.dailyMinutes)
        return model.answers.reminders.dailyReminderOn
            ? L10n.text(.onboardingDoneGoalWithTime, minutes, model.reminderTimeText)
            : L10n.text(.onboardingDailyMinutes, minutes)
    }

    /// The chosen goals' titles, in the order the goals screen lists them.
    private var focusText: String {
        ReadingGoal.allCases
            .filter { model.answers.goals.contains($0) }
            .map { L10n.text(GoalCopy.title($0)) }
            .formatted(.list(type: .and).locale(Locale(identifier: model.answers.language)))
    }
}

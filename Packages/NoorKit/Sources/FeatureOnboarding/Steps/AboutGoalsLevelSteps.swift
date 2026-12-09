import NoorDesign
import NoorI18n
import NoorModel
import SwiftUI

/// Text keys and icons for each goal, shared by the goals and summary screens.
enum GoalCopy {
    static func title(_ goal: ReadingGoal) -> L10nKey {
        switch goal {
        case .daily: .onboardingGoalsDailyTitle
        case .meaning: .onboardingGoalsMeaningTitle
        case .recite: .onboardingGoalsReciteTitle
        case .memorize: .onboardingGoalsMemorizeTitle
        case .khatm: .onboardingGoalsKhatmTitle
        }
    }

    static func body(_ goal: ReadingGoal) -> L10nKey {
        switch goal {
        case .daily: .onboardingGoalsDailyBody
        case .meaning: .onboardingGoalsMeaningBody
        case .recite: .onboardingGoalsReciteBody
        case .memorize: .onboardingGoalsMemorizeBody
        case .khatm: .onboardingGoalsKhatmBody
        }
    }

    static func symbol(_ goal: ReadingGoal) -> String {
        switch goal {
        case .daily: "book.closed"
        case .meaning: "globe"
        case .recite: "mic"
        case .memorize: "arrow.triangle.2.circlepath"
        case .khatm: "calendar"
        }
    }
}

/// Screen 4: first name and how to be greeted. Optional; Skip moves on.
struct AboutStepView: View {
    @Bindable var model: OnboardingViewModel
    @FocusState private var nameFocused: Bool

    var body: some View {
        OnboardingStepScaffold(
            step: .about,
            title: L10n.text(.onboardingAboutTitle),
            onBack: { model.goBack() },
            onSkip: { model.goNext() }
        ) {
            VStack(alignment: .leading, spacing: 0) {
                (Text(L10n.text(.onboardingAboutName)) + Text(" ") +
                    Text(L10n.text(.onboardingAboutOptional)).fontWeight(.medium))
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(OnboardingTheme.secondary)
                    .padding(.horizontal, 4)
                    .padding(.bottom, 8)
                TextField(L10n.text(.onboardingAboutNamePlaceholder), text: $model.answers.firstName)
                    .font(.system(size: 16, weight: .medium))
                    .foregroundStyle(OnboardingTheme.ink)
                    .textContentType(.givenName)
                    .submitLabel(.done)
                    .focused($nameFocused)
                    .padding(.horizontal, 16)
                    .frame(height: 52)
                    .overlay(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .strokeBorder(nameFocused ? OnboardingTheme.selectedBorder : OnboardingTheme.hairline, lineWidth: 1)
                    )
                    .onChange(of: model.answers.firstName) { _, new in
                        if new.count > ReaderProfile.maxNameLength {
                            model.answers.firstName = String(new.prefix(ReaderProfile.maxNameLength))
                        }
                    }

                Text(L10n.text(.onboardingAboutIAm))
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(OnboardingTheme.secondary)
                    .padding(.horizontal, 4)
                    .padding(.top, 22)
                    .padding(.bottom, 8)

                VStack(spacing: 10) {
                    greetingRow(.brother, .onboardingAboutBrother) { arabicTile("أخ") }
                    greetingRow(.sister, .onboardingAboutSister) { arabicTile("أخت") }
                    greetingRow(.preferNot, .onboardingAboutPreferNot) {
                        Image(systemName: "minus.circle")
                            .foregroundStyle(OnboardingTheme.ink)
                    }
                }

                OnboardingNote(systemImage: "lock", text: Text(L10n.text(.onboardingAboutNote)))
                    .padding(.top, 16)
            }
        } footer: {
            Button(L10n.text(.onboardingContinue)) {
                nameFocused = false
                model.goNext()
            }
            .buttonStyle(OnboardingPrimaryButtonStyle())
        }
    }

    private func greetingRow(_ greeting: ReaderGreeting, _ key: L10nKey, @ViewBuilder icon: () -> some View) -> some View {
        OnboardingChoiceRow(
            title: L10n.text(key),
            isSelected: model.answers.greeting == greeting,
            action: { model.answers.greeting = greeting },
            icon: icon
        )
    }

    private func arabicTile(_ word: String) -> some View {
        Text(word)
            .font(QuranTypography.arabic(.uthmani, size: 20))
            .foregroundStyle(OnboardingTheme.ink)
            .environment(\.layoutDirection, .rightToLeft)
            .accessibilityHidden(true)
    }
}

/// Screen 5: reasons for reading. Pick any number.
struct GoalsStepView: View {
    @Bindable var model: OnboardingViewModel

    var body: some View {
        OnboardingStepScaffold(
            step: .goals,
            title: L10n.text(.onboardingGoalsTitle),
            subtitle: L10n.text(.onboardingGoalsSubtitle),
            onBack: { model.goBack() }
        ) {
            VStack(spacing: 10) {
                ForEach(ReadingGoal.allCases, id: \.self) { goal in
                    let selected = model.answers.goals.contains(goal)
                    OnboardingChoiceRow(
                        title: L10n.text(GoalCopy.title(goal)),
                        detail: L10n.text(GoalCopy.body(goal)),
                        isSelected: selected,
                        isMultiple: true,
                        action: { model.toggleGoal(goal) }
                    ) {
                        Image(systemName: GoalCopy.symbol(goal))
                            .font(.system(size: 17, weight: .semibold))
                            .foregroundStyle(selected ? OnboardingTheme.accent : OnboardingTheme.ink)
                    }
                }
            }
        } footer: {
            Button(L10n.text(.onboardingContinue), action: { model.goNext() })
                .buttonStyle(OnboardingPrimaryButtonStyle())
        }
    }
}

/// Screen 6: how comfortable the reader is with Arabic. Sets the reading-view defaults.
struct LevelStepView: View {
    @Bindable var model: OnboardingViewModel

    private struct Sample: Identifiable {
        let level: ArabicLevel
        let arabic: String
        let title: L10nKey
        let detail: L10nKey
        var id: ArabicLevel { level }
    }

    private static let samples = [
        Sample(level: .starting, arabic: "ا ب", title: .onboardingLevelStartingTitle, detail: .onboardingLevelStartingBody),
        Sample(level: .slow, arabic: "بِسْمِ", title: .onboardingLevelSlowTitle, detail: .onboardingLevelSlowBody),
        Sample(level: .fluent, arabic: "ٱلْحَمْدُ", title: .onboardingLevelFluentTitle, detail: .onboardingLevelFluentBody),
        Sample(level: .hafiz, arabic: "حافظ", title: .onboardingLevelHafizTitle, detail: .onboardingLevelHafizBody),
    ]

    var body: some View {
        OnboardingStepScaffold(
            step: .level,
            title: L10n.text(.onboardingLevelTitle),
            subtitle: L10n.text(.onboardingLevelSubtitle),
            onBack: { model.goBack() }
        ) {
            VStack(spacing: 10) {
                ForEach(Self.samples) { sample in
                    OnboardingChoiceRow(
                        title: L10n.text(sample.title),
                        detail: L10n.text(sample.detail),
                        isSelected: model.answers.level == sample.level,
                        action: { model.selectLevel(sample.level) }
                    ) {
                        Text(sample.arabic)
                            .font(QuranTypography.arabic(.uthmani, size: 17))
                            .foregroundStyle(OnboardingTheme.ink)
                            .lineLimit(1)
                            .minimumScaleFactor(0.6)
                            .accessibilityHidden(true)
                    }
                }
                if let level = model.answers.level, OnboardingFlow.wantsReadingHelp(level) {
                    OnboardingNote(systemImage: "sparkles", text: Text(L10n.text(.onboardingLevelHelpNote)))
                        .padding(.top, 6)
                        .transition(.opacity)
                }
            }
            .animation(.easeOut(duration: 0.2), value: model.answers.level)
        } footer: {
            Button(L10n.text(.onboardingContinue), action: { model.goNext() })
                .buttonStyle(OnboardingPrimaryButtonStyle())
                .disabled(model.answers.level == nil)
        }
    }
}

import NoorDesign
import NoorI18n
import SwiftUI

/// Screen 8: minutes a day, the reminder time, and Verse of the Day.
/// Nothing is scheduled here; the reminders start once onboarding finishes.
struct DailyGoalStepView: View {
    @Bindable var model: OnboardingViewModel

    private let columns = [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)]

    var body: some View {
        OnboardingStepScaffold(
            step: .daily,
            title: L10n.text(.onboardingDailyTitle),
            subtitle: L10n.text(.onboardingDailySubtitle),
            onBack: { model.goBack() }
        ) {
            VStack(spacing: 16) {
                LazyVGrid(columns: columns, spacing: 10) {
                    ForEach(DailyGoalChoice.allCases, id: \.self) { choice in
                        goalTile(choice)
                    }
                }

                OnboardingCard {
                    OnboardingToggleRow(
                        title: L10n.text(.onboardingDailyReminder),
                        detail: L10n.text(.onboardingDailyReminderHint),
                        isOn: $model.answers.reminders.dailyReminderOn,
                        showsDivider: true
                    )
                    if model.answers.reminders.dailyReminderOn {
                        DatePicker(
                            L10n.text(.onboardingDailyReminderTime),
                            selection: $model.reminderTime,
                            displayedComponents: .hourAndMinute
                        )
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(OnboardingTheme.ink)
                        .environment(\.locale, Locale(identifier: model.answers.language))
                        .padding(.vertical, 8)
                        .overlay(alignment: .bottom) { OnboardingTheme.hairline.frame(height: 1) }
                    }
                    OnboardingToggleRow(
                        title: L10n.text(.onboardingDailyVerse),
                        detail: L10n.text(.onboardingDailyVerseHint),
                        isOn: $model.answers.reminders.verseOfDayOn
                    )
                }
                .animation(.easeOut(duration: 0.2), value: model.answers.reminders.dailyReminderOn)
            }
        } footer: {
            Button(L10n.text(.onboardingDailyCta), action: { model.goNext() })
                .buttonStyle(OnboardingPrimaryButtonStyle())
        }
    }

    private func goalTile(_ choice: DailyGoalChoice) -> some View {
        let selected = model.answers.dailyMinutes == choice.rawValue
        return Button {
            model.answers.dailyMinutes = choice.rawValue
        } label: {
            VStack(alignment: .leading, spacing: 8) {
                Text(L10n.text(.onboardingDailyMinutes, String(choice.rawValue)))
                    .font(.system(size: 26, weight: .heavy))
                    .foregroundStyle(OnboardingTheme.ink)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                Text(L10n.text(label(choice)))
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(selected ? OnboardingTheme.accent : OnboardingTheme.secondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(16)
            .background(selected ? OnboardingTheme.selectedFill : OnboardingTheme.background,
                        in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .strokeBorder(selected ? OnboardingTheme.selectedBorder : OnboardingTheme.hairline,
                                  lineWidth: selected ? 2 : 1)
            )
            .contentShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    private func label(_ choice: DailyGoalChoice) -> L10nKey {
        switch choice {
        case .easy: .onboardingDailyEasy
        case .steady: .onboardingDailySteady
        case .focused: .onboardingDailyFocused
        case .serious: .onboardingDailySerious
        }
    }
}

/// Screen 9: shown only when a reminder is on and iOS hasn't asked yet.
/// The system prompt appears only after the reader taps "Allow".
struct NotifyStepView: View {
    @Bindable var model: OnboardingViewModel
    @State private var isAsking = false

    var body: some View {
        OnboardingStepScaffold(
            step: .notify,
            title: L10n.text(.onboardingNotifyTitle),
            subtitle: L10n.text(.onboardingNotifySubtitle),
            onBack: { model.goBack() }
        ) {
            VStack(spacing: 16) {
                VStack(spacing: 12) {
                    if model.answers.reminders.verseOfDayOn {
                        banner(
                            title: L10n.text(.onboardingDailyVerse),
                            time: L10n.text(.onboardingNotifyNow),
                            body: L10n.text(.onboardingNotifyVerseBody, "Al-Fatihah", "1:1")
                        )
                    }
                    if model.answers.reminders.dailyReminderOn {
                        banner(
                            title: L10n.text(.onboardingNotifyReminderTitle),
                            time: model.reminderTimeText,
                            body: L10n.text(.onboardingNotifyReminderBody, String(model.answers.dailyMinutes))
                        )
                        .opacity(0.85)
                    }
                }
                .padding(.vertical, 26)
                .padding(.horizontal, 16)
                .frame(maxWidth: .infinity, minHeight: 220)
                .background(OnboardingTheme.pastelCard, in: RoundedRectangle(cornerRadius: 26, style: .continuous))
                .accessibilityElement(children: .combine)

                OnboardingNote(systemImage: "bell.badge", text: Text(L10n.text(.onboardingNotifyNote)))
            }
        } footer: {
            Button(L10n.text(.onboardingNotifyAllow)) {
                isAsking = true
                Task {
                    await model.allowNotifications()
                    isAsking = false
                }
            }
            .buttonStyle(OnboardingPrimaryButtonStyle())
            .disabled(isAsking)
            Button(L10n.text(.onboardingNotifyNotNow), action: { model.skipNotifications() })
                .buttonStyle(OnboardingTextButtonStyle())
                .disabled(isAsking)
        }
    }

    private func banner(title: String, time: String, body: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Image("NoorLogo", bundle: .main)
                .resizable()
                .scaledToFit()
                .frame(width: 38, height: 38)
                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
            VStack(alignment: .leading, spacing: 3) {
                HStack {
                    Text(title)
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(OnboardingTheme.ink)
                    Spacer(minLength: 6)
                    Text(time)
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(OnboardingTheme.secondary)
                }
                Text(body)
                    .font(.system(size: 13.5, weight: .medium))
                    .foregroundStyle(OnboardingTheme.noteText)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(14)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        .shadow(color: Color.black.opacity(0.12), radius: 17, y: 14)
    }
}

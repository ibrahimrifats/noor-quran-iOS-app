import NoorDesign
import SwiftUI

/// The onboarding flow: one screen at a time over the design's white canvas
/// and top glow. The model decides the order (and skips); this view only
/// shows the current step and animates between steps.
public struct OnboardingView: View {
    @Bindable var model: OnboardingViewModel
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    public init(model: OnboardingViewModel) {
        self.model = model
    }

    public var body: some View {
        ZStack(alignment: .topLeading) {
            OnboardingTheme.background.ignoresSafeArea()
            glow
            screen
                .id(model.step)
                .transition(transition)
        }
        // A new UI language rebuilds every label in it.
        .id(model.languageRevision)
        .animation(reduceMotion ? .easeInOut(duration: 0.2) : .spring(response: 0.42, dampingFraction: 0.9), value: model.step)
        .task { await model.start() }
    }

    @ViewBuilder private var screen: some View {
        switch model.step {
        case .welcome: WelcomeStepView(onStart: { model.goNext() })
        case .language: LanguageStepView(model: model)
        case .country: CountryStepView(model: model)
        case .about: AboutStepView(model: model)
        case .goals: GoalsStepView(model: model)
        case .level: LevelStepView(model: model)
        case .style: ReadingStyleStepView(model: model)
        case .daily: DailyGoalStepView(model: model)
        case .notify: NotifyStepView(model: model)
        case .mic: MicStepView(model: model)
        case .model: ModelStepView(model: model)
        case .sync: SyncStepView(model: model)
        case .done: DoneStepView(model: model)
        }
    }

    /// Welcome and All set get the large glow; question screens a small one, top trailing.
    private var glow: some View {
        GeometryReader { proxy in
            let strong = model.step == .welcome || model.step == .done
            Circle()
                .fill(OnboardingTheme.glow(strong: strong))
                .frame(width: strong ? 670 : 360, height: strong ? 620 : 360)
                .position(
                    x: strong ? proxy.size.width / 2 : proxy.size.width + 60,
                    y: strong ? 110 : 20
                )
                .ignoresSafeArea()
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    /// Forward slides in from the trailing edge, back from the leading edge
    /// (mirrored in right-to-left languages by SwiftUI itself).
    private var transition: AnyTransition {
        guard !reduceMotion else { return .opacity }
        let forward = model.movedForward
        return .asymmetric(
            insertion: .move(edge: forward ? .trailing : .leading).combined(with: .opacity),
            removal: .move(edge: forward ? .leading : .trailing).combined(with: .opacity)
        )
    }
}

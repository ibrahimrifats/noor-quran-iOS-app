import Foundation
import NoorData
import NoorDesign
import NoorI18n
import NoorModel
import Observation
import SwiftUI

@Observable
@MainActor
public final class DashboardViewModel {
    public private(set) var stats: ActivityStats = ActivityLog.empty.stats()
    public private(set) var ramadanPlan: RamadanPlan?

    private let activity: any ActivityStore
    private let ramadan: any RamadanPlanStore
    private let analytics: any AnalyticsTracker

    public init(
        activity: any ActivityStore,
        ramadan: any RamadanPlanStore,
        analytics: any AnalyticsTracker = NoAnalyticsTracker()
    ) {
        self.activity = activity
        self.ramadan = ramadan
        self.analytics = analytics
    }

    public func load() async {
        let log = await activity.log()
        stats = log.stats()
        ramadanPlan = await ramadan.plan()
    }

    public func updateDailyGoal(_ minutes: Int) async {
        await activity.setDailyGoal(minutes)
        analytics.log(.dailyGoalSet(minutes: minutes))
        await load()
    }
}

/// Apple-HIG Dashboard tab: daily reading goal, streaks, 7-day chart,
/// Ramadan Plan card, and Feedback card.
public struct DashboardView: View {
    @State private var model: DashboardViewModel
    private let onOpenRamadan: () -> Void
    private let onOpenFeedback: () -> Void
    private let onStartReading: () -> Void

    public init(
        model: DashboardViewModel,
        onOpenRamadan: @escaping () -> Void,
        onOpenFeedback: @escaping () -> Void,
        onStartReading: @escaping () -> Void
    ) {
        _model = State(initialValue: model)
        self.onOpenRamadan = onOpenRamadan
        self.onOpenFeedback = onOpenFeedback
        self.onStartReading = onStartReading
    }

    public var body: some View {
        List {
            Section {
                todayGoalCard
            }

            Section {
                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                    metricTile(
                        icon: "flame.fill",
                        color: NoorTheme.warn,
                        value: "\(model.stats.currentStreak)",
                        label: L10n.text(.dashboardCurrentStreak)
                    )
                    metricTile(
                        icon: "trophy.fill",
                        color: NoorTheme.gold,
                        value: "\(model.stats.longestStreak)",
                        label: L10n.text(.dashboardLongestStreak)
                    )
                    metricTile(
                        icon: "book.fill",
                        color: NoorTheme.accent,
                        value: "\(model.stats.totalAyat)",
                        label: L10n.text(.dashboardAyatRead)
                    )
                    metricTile(
                        icon: "waveform",
                        color: NoorTheme.accent,
                        value: "\(model.stats.totalPracticeSessions)",
                        label: L10n.text(.dashboardPractice)
                    )
                }
                .listRowBackground(Color.clear)
                .listRowInsets(EdgeInsets(top: 4, leading: 0, bottom: 4, trailing: 0))
            }

            Section(L10n.text(.dashboardThisWeek)) {
                weekBarChart
            }

            Section(L10n.text(.ramadanTitle)) {
                ramadanCard
            }

            Section(L10n.text(.feedbackTitle)) {
                feedbackCard
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle(L10n.text(.tabsDashboard))
        .task { await model.load() }
    }

    private var todayGoalCard: some View {
        HStack(spacing: 16) {
            ZStack {
                Circle()
                    .stroke(NoorTheme.subtleTint, lineWidth: 8)
                Circle()
                    .trim(from: 0, to: model.stats.goalProgress)
                    .stroke(NoorTheme.brandGradient, style: StrokeStyle(lineWidth: 8, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                Text("\(model.stats.todayMinutes)m")
                    .font(.headline.monospacedDigit())
            }
            .frame(width: 68, height: 68)

            VStack(alignment: .leading, spacing: 4) {
                Text(L10n.text(.dashboardToday))
                    .font(.headline)
                Text("\(model.stats.todayMinutes) / \(model.stats.dailyGoalMinutes) min")
                    .font(.subheadline.monospacedDigit())
                    .foregroundStyle(.secondary)
                Button(L10n.text(.dashboardStartReading), action: onStartReading)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(NoorTheme.accent)
                    .padding(.top, 2)
            }
            Spacer()
        }
        .padding(.vertical, 6)
    }

    private func metricTile(icon: String, color: Color, value: String, label: String) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Image(systemName: icon)
                .font(.title3)
                .foregroundStyle(color)
            Text(value)
                .font(.title2.bold().monospacedDigit())
            Text(label)
                .font(.caption)
                .foregroundStyle(.secondary)
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(NoorTheme.cardBackground, in: RoundedRectangle(cornerRadius: 14))
    }

    private var weekBarChart: some View {
        let maxMinutes = max(model.stats.dailyGoalMinutes, model.stats.lastSevenDays.map(\.minutes).max() ?? 1)
        return HStack(alignment: .bottom, spacing: 10) {
            ForEach(model.stats.lastSevenDays) { day in
                VStack(spacing: 6) {
                    let ratio = CGFloat(day.minutes) / CGFloat(max(1, maxMinutes))
                    RoundedRectangle(cornerRadius: 6)
                        .fill(day.minutes > 0 ? AnyShapeStyle(NoorTheme.brandGradient) : AnyShapeStyle(NoorTheme.subtleTint))
                        .frame(height: max(8, ratio * 76))
                    Text(String(day.dayKey.suffix(2)))
                        .font(.caption2.monospacedDigit())
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity)
            }
        }
        .frame(height: 100, alignment: .bottom)
        .padding(.vertical, 6)
    }

    private var ramadanCard: some View {
        Button(action: onOpenRamadan) {
            HStack(spacing: 14) {
                Image(systemName: "moon.stars.fill")
                    .font(.title2)
                    .foregroundStyle(.white)
                    .frame(width: 44, height: 44)
                    .background(NoorTheme.brandGradient, in: RoundedRectangle(cornerRadius: 12))

                VStack(alignment: .leading, spacing: 3) {
                    Text(L10n.text(.ramadanYourPlan))
                        .font(.headline)
                        .foregroundStyle(.primary)
                    if let plan = model.ramadanPlan {
                        Text("\(plan.pagesCompleted) / \(plan.totalPagesTarget) \(L10n.text(.ramadanUnitsPages)) · \(L10n.text(.ramadanJuz)) \(plan.currentJuz)")
                            .font(.caption.monospacedDigit())
                            .foregroundStyle(.secondary)
                    } else {
                        Text(L10n.text(.ramadanPrepare))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .lineLimit(2)
                    }
                }
                Spacer()
                Image(systemName: "chevron.forward")
                    .font(.caption)
                    .foregroundStyle(.tertiary)
            }
            .padding(.vertical, 4)
        }
    }

    private var feedbackCard: some View {
        Button(action: onOpenFeedback) {
            HStack(spacing: 14) {
                Image(systemName: "bubble.left.and.text.bubble.right.fill")
                    .font(.title3)
                    .foregroundStyle(NoorTheme.accent)
                    .frame(width: 42, height: 42)
                    .background(NoorTheme.subtleTint, in: RoundedRectangle(cornerRadius: 11))

                VStack(alignment: .leading, spacing: 2) {
                    Text(L10n.text(.feedbackOpen))
                        .font(.headline)
                        .foregroundStyle(.primary)
                    Text(L10n.text(.feedbackIntro))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                }
                Spacer()
                Image(systemName: "chevron.forward")
                    .font(.caption)
                    .foregroundStyle(.tertiary)
            }
            .padding(.vertical, 4)
        }
    }
}

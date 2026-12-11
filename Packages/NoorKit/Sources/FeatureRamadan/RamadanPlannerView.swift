import Foundation
import NoorData
import NoorDesign
import NoorI18n
import NoorModel
import Observation
import SwiftUI

@Observable
@MainActor
public final class RamadanViewModel {
    public private(set) var plan: RamadanPlan?
    public var draftKhatmTarget: Int = 1
    public var draftTotalDays: Int = 30
    public var draftUnit: RamadanUnit = .pages
    public var draftSessionsPerDay: Int = 5
    public var isEditingPlan: Bool = false

    private let store: any RamadanPlanStore
    private let analytics: any AnalyticsTracker

    public init(store: any RamadanPlanStore, analytics: any AnalyticsTracker = NoAnalyticsTracker()) {
        self.store = store
        self.analytics = analytics
    }

    public func load() async {
        plan = await store.plan()
        if let plan {
            draftKhatmTarget = plan.khatmTarget
            draftTotalDays = plan.totalDays
            draftUnit = plan.unit
            draftSessionsPerDay = plan.sessionsPerDay
        }
    }

    public func savePlan() async {
        let isNew = plan == nil
        let existingPages = plan?.pagesCompleted ?? 0
        let updated = RamadanPlan(
            khatmTarget: draftKhatmTarget,
            totalDays: draftTotalDays,
            unit: draftUnit,
            startDate: plan?.startDate ?? Date(),
            pagesCompleted: existingPages,
            sessionsPerDay: draftSessionsPerDay
        )
        try? await store.save(updated)
        plan = updated
        isEditingPlan = false
        analytics.log(.ramadanPlanSaved(
            isNew: isNew,
            khatms: updated.khatmTarget,
            days: updated.totalDays,
            hasSessions: updated.sessionsPerDay > 0
        ))
    }

    public func logPages(_ count: Int) async {
        try? await store.record(ReadingEvent(pagesRead: count))
        plan = await store.plan()
        analytics.log(.ramadanPagesLogged(pages: count))
    }
}

/// Full Apple-HIG Ramadan Reading Planner (Task 021).
public struct RamadanPlannerView: View {
    @State private var model: RamadanViewModel
    private let onOpenReader: (ReaderDestination) -> Void
    @Environment(\.dismiss) private var dismiss

    public init(model: RamadanViewModel, onOpenReader: @escaping (ReaderDestination) -> Void) {
        _model = State(initialValue: model)
        self.onOpenReader = onOpenReader
    }

    public var body: some View {
        NavigationStack {
            Group {
                if let plan = model.plan, !model.isEditingPlan {
                    activePlanView(plan)
                } else {
                    setupPlanView
                }
            }
            .navigationTitle(L10n.text(.ramadanTitle))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(L10n.text(.settingsClose)) { dismiss() }
                }
                if model.plan != nil && !model.isEditingPlan {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button(L10n.text(.ramadanReviewPlan)) {
                            model.isEditingPlan = true
                        }
                    }
                }
            }
            .task { await model.load() }
        }
        .tint(NoorTheme.accent)
    }

    private var setupPlanView: some View {
        Form {
            Section {
                VStack(spacing: 8) {
                    Image(systemName: "moon.stars.fill")
                        .font(.system(size: 38))
                        .foregroundStyle(NoorTheme.brandGradient)
                    Text(L10n.text(.ramadanTargetQuestion))
                        .font(.headline)
                        .multilineTextAlignment(.center)
                    Text(L10n.text(.ramadanPrepare))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 8)
            }

            Section(L10n.text(.ramadanYourPlan)) {
                Stepper(value: $model.draftKhatmTarget, in: 1...5) {
                    HStack {
                        Text(L10n.text(.ramadanKhatmProgress))
                        Spacer()
                        Text("\(model.draftKhatmTarget)x")
                            .font(.headline.monospacedDigit())
                            .foregroundStyle(NoorTheme.accent)
                    }
                }

                Stepper(value: $model.draftTotalDays, in: 10...30) {
                    HStack {
                        Text(L10n.text(.ramadanDays))
                        Spacer()
                        Text("\(model.draftTotalDays)")
                            .font(.headline.monospacedDigit())
                    }
                }

                Picker(L10n.text(.ramadanUnit), selection: $model.draftUnit) {
                    Text(L10n.text(.ramadanUnitsPages)).tag(RamadanUnit.pages)
                    Text(L10n.text(.ramadanUnitsJuz)).tag(RamadanUnit.juz)
                }
                .pickerStyle(.segmented)

                Stepper(value: $model.draftSessionsPerDay, in: 1...6) {
                    HStack {
                        Text(L10n.text(.ramadanSessions))
                        Spacer()
                        Text("\(model.draftSessionsPerDay)")
                            .font(.headline.monospacedDigit())
                    }
                }
            }

            Section {
                let preview = RamadanPlan(
                    khatmTarget: model.draftKhatmTarget,
                    totalDays: model.draftTotalDays,
                    unit: model.draftUnit,
                    sessionsPerDay: model.draftSessionsPerDay
                )
                HStack {
                    Text(L10n.text(.ramadanEachDay))
                    Spacer()
                    Text("\(preview.pagesPerDay) \(L10n.text(.ramadanUnitsPages))")
                        .font(.headline.monospacedDigit())
                        .foregroundStyle(NoorTheme.accent)
                }
                HStack {
                    Text(L10n.text(.ramadanTodaySessions))
                    Spacer()
                    Text("\(preview.pagesPerSession) \(L10n.text(.ramadanUnitsPages))")
                        .foregroundStyle(.secondary)
                        .monospacedDigit()
                }
            }

            Section {
                Button {
                    Task { await model.savePlan() }
                } label: {
                    Text(model.plan == nil ? L10n.text(.ramadanStart) : L10n.text(.ramadanSave))
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 4)
                }
            }
        }
    }

    private func activePlanView(_ plan: RamadanPlan) -> some View {
        List {
            Section {
                VStack(spacing: 14) {
                    ZStack {
                        Circle()
                            .stroke(NoorTheme.subtleTint, lineWidth: 12)
                        Circle()
                            .trim(from: 0, to: plan.progressFraction)
                            .stroke(NoorTheme.brandGradient, style: StrokeStyle(lineWidth: 12, lineCap: .round))
                            .rotationEffect(.degrees(-90))
                        VStack(spacing: 2) {
                            Text("\(Int((plan.progressFraction * 100).rounded()))%")
                                .font(.title.bold().monospacedDigit())
                            Text("\(plan.pagesCompleted) / \(plan.totalPagesTarget)")
                                .font(.caption.monospacedDigit())
                                .foregroundStyle(.secondary)
                        }
                    }
                    .frame(width: 128, height: 128)
                    .padding(.top, 8)

                    HStack(spacing: 20) {
                        statPill(title: L10n.text(.ramadanJuz), value: "\(plan.currentJuz)")
                        statPill(title: L10n.text(.ramadanEachDay), value: "\(plan.pagesPerDay)")
                        statPill(title: L10n.text(.ramadanDaysLeft), value: "\(plan.daysRemaining())")
                    }
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 8)
            }

            Section(L10n.text(.ramadanTodaySessions)) {
                Button {
                    Task { await model.logPages(plan.pagesPerSession) }
                } label: {
                    Label("+\(plan.pagesPerSession) \(L10n.text(.ramadanUnitsPages))", systemImage: "checkmark.circle.fill")
                        .font(.headline)
                        .foregroundStyle(NoorTheme.accent)
                }

                Button {
                    Task { await model.logPages(plan.pagesPerDay) }
                } label: {
                    Label("+\(plan.pagesPerDay) \(L10n.text(.ramadanUnitsPages))", systemImage: "star.circle.fill")
                        .foregroundStyle(.primary)
                }
            }

            Section {
                Button {
                    dismiss()
                    onOpenReader(ReaderDestination(surahNumber: 1, mode: .read))
                } label: {
                    Label(L10n.text(.surahsStartReading), systemImage: "book.fill")
                }

                Button {
                    dismiss()
                    onOpenReader(ReaderDestination(surahNumber: 1, mode: .ai))
                } label: {
                    Label(L10n.text(.ramadanReadWithAi), systemImage: "mic.fill")
                        .foregroundStyle(NoorTheme.accent)
                }
            }
        }
        .listStyle(.insetGrouped)
    }

    private func statPill(title: String, value: String) -> some View {
        VStack(spacing: 2) {
            Text(value)
                .font(.headline.monospacedDigit())
            Text(title)
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
        .frame(minWidth: 72)
        .padding(.vertical, 8)
        .padding(.horizontal, 10)
        .background(NoorTheme.groupedBackground, in: RoundedRectangle(cornerRadius: 10))
    }
}

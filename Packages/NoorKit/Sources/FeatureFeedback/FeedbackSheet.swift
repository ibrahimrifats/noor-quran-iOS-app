import Foundation
import NoorData
import NoorDesign
import NoorI18n
import NoorModel
import Observation
import SwiftUI

@Observable
@MainActor
public final class FeedbackViewModel {
    public var rating: Int = 5
    public var type: FeedbackType = .idea
    public var area: FeedbackArea = .reader
    public var message: String = ""
    public var includeDeviceInfo: Bool = true
    public private(set) var isSending: Bool = false
    public private(set) var isSent: Bool = false
    public private(set) var errorMessage: String?

    private let sender: any FeedbackSender
    private let pagePath: String
    private let analytics: any AnalyticsTracker

    public init(sender: any FeedbackSender, pagePath: String, analytics: any AnalyticsTracker = NoAnalyticsTracker()) {
        self.sender = sender
        self.pagePath = pagePath
        self.analytics = analytics
    }

    public var remainingCharacters: Int {
        max(0, FeedbackInput.maxMessageLength - message.count)
    }

    public var canSubmit: Bool {
        !isSending && !message.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            && message.count <= FeedbackInput.maxMessageLength
    }

    public func submit() async {
        errorMessage = nil
        let input = FeedbackInput(
            rating: rating,
            type: type,
            area: area,
            message: message,
            includeDeviceInfo: includeDeviceInfo,
            pagePath: pagePath
        )
        guard input.isValid else {
            errorMessage = message.count > FeedbackInput.maxMessageLength
                ? L10n.text(.feedbackErrorsMessageTooLong)
                : L10n.text(.feedbackErrorsContentRequired)
            return
        }

        isSending = true
        defer { isSending = false }
        do {
            try await sender.send(input)
            isSent = true
            analytics.log(.feedbackSubmit)
        } catch FeedbackError.rateLimited {
            errorMessage = L10n.text(.feedbackErrorsTooFast)
        } catch {
            errorMessage = L10n.text(.feedbackErrorsFailed)
        }
    }
}

/// Native Apple-HIG sheet for submitting feedback (Task 023).
public struct FeedbackSheet: View {
    @State private var model: FeedbackViewModel
    @Environment(\.dismiss) private var dismiss

    public init(model: FeedbackViewModel) {
        _model = State(initialValue: model)
    }

    public var body: some View {
        NavigationStack {
            Group {
                if model.isSent {
                    thankYouView
                } else {
                    formView
                }
            }
            .navigationTitle(L10n.text(.feedbackTitle))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(L10n.text(.feedbackClose)) { dismiss() }
                }
            }
        }
        .tint(NoorTheme.accent)
    }

    private var formView: some View {
        Form {
            Section(L10n.text(.feedbackRatingLabel)) {
                HStack(spacing: 12) {
                    ForEach(1...5, id: \.self) { star in
                        Button {
                            model.rating = star
                        } label: {
                            Image(systemName: star <= model.rating ? "star.fill" : "star")
                                .font(.title2)
                                .foregroundStyle(star <= model.rating ? Color.orange : Color.secondary.opacity(0.4))
                        }
                        .buttonStyle(.plain)
                    }
                    Spacer()
                }
                .padding(.vertical, 4)
            }

            Section(L10n.text(.feedbackTypeLabel)) {
                Picker(L10n.text(.feedbackTypeLabel), selection: $model.type) {
                    Text(L10n.text(.feedbackTypesIdea)).tag(FeedbackType.idea)
                    Text(L10n.text(.feedbackTypesBug)).tag(FeedbackType.bug)
                    Text(L10n.text(.feedbackTypesContent)).tag(FeedbackType.content)
                    Text(L10n.text(.feedbackTypesPraise)).tag(FeedbackType.praise)
                }
                .pickerStyle(.segmented)
            }

            Section {
                TextField(
                    L10n.text(.feedbackMessagePlaceholder),
                    text: $model.message,
                    axis: .vertical
                )
                .lineLimit(4...8)

                HStack {
                    Text(L10n.text(.feedbackPrivacyNote))
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                    Spacer()
                    Text("\(model.remainingCharacters)")
                        .font(.caption2.monospacedDigit())
                        .foregroundStyle(model.remainingCharacters < 50 ? .orange : .secondary)
                }
            } header: {
                Text(L10n.text(.feedbackMessageLabel))
            }

            Section {
                Toggle(L10n.text(.feedbackDeviceInfoTitle), isOn: $model.includeDeviceInfo)
            }

            if let error = model.errorMessage {
                Section {
                    Text(error)
                        .font(.footnote)
                        .foregroundStyle(.red)
                }
            }

            Section {
                Button {
                    Task { await model.submit() }
                } label: {
                    HStack {
                        Spacer()
                        if model.isSending {
                            ProgressView()
                        } else {
                            Text(L10n.text(.feedbackSend))
                                .font(.headline)
                        }
                        Spacer()
                    }
                }
                .disabled(!model.canSubmit)
            }
        }
    }

    private var thankYouView: some View {
        VStack(spacing: 16) {
            Spacer()
            Image(systemName: "checkmark.circle.fill")
                .font(.system(size: 56))
                .foregroundStyle(NoorTheme.accent)
            Text(L10n.text(.feedbackThanksTitle))
                .font(.title2.bold())
            Text(L10n.text(.feedbackThanksBody))
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 32)
            Spacer()
            Button(L10n.text(.feedbackDone)) { dismiss() }
                .buttonStyle(.borderedProminent)
                .tint(NoorTheme.accent)
                .padding(.bottom, 24)
        }
    }
}

import NoorDesign
import NoorI18n
import NoorModel
import NoorRecitation
import SwiftUI

/// Presents post-take recitation checks grouped by category, with optional
/// book citations for tajweed rules and the mandatory disclaimer footer.
public struct TajweedChecksSheet: View {
    private struct CategorySection: Identifiable {
        let category: CheckCategory
        let items: [RecitationCheck]
        var id: CheckCategory { category }
    }

    private let sections: [CategorySection]
    private let formatter: RecitationCheckText
    private let arabicWords: [String]
    private let canShowArabicWords: Bool
    private let script: ArabicScript
    @Environment(\.dismiss) private var dismiss

    public init(
        checks: [RecitationCheck],
        tokens: [String],
        arabicWords: [String] = [],
        script: ArabicScript = .uthmani
    ) {
        self.formatter = RecitationCheckText(tokens: tokens)
        self.arabicWords = arabicWords
        self.canShowArabicWords = !arabicWords.isEmpty
            && checks.allSatisfy { $0.wordIndex >= 0 && $0.wordIndex < arabicWords.count }
        self.script = script

        let grouped = Dictionary(grouping: checks, by: \.category)
        self.sections = CheckCategory.allCases.compactMap { category in
            guard let items = grouped[category], !items.isEmpty else { return nil }
            return CategorySection(category: category, items: items)
        }
    }

    public var body: some View {
        NavigationStack {
            List {
                ForEach(sections) { section in
                    Section(categoryTitle(section.category)) {
                        ForEach(section.items) { check in
                            checkRow(check)
                        }
                    }
                }

                Section {
                    Text(L10n.text(.micDisclaimer))
                        .font(.caption)
                        .foregroundStyle(NoorTheme.muted)
                }
            }
            .listStyle(.insetGrouped)
            .navigationTitle(L10n.text(.tajweedChecksSheetTitle))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(L10n.text(.micDeniedClose)) {
                        dismiss()
                    }
                }
            }
        }
    }

    private func checkRow(_ check: RecitationCheck) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                if canShowArabicWords {
                    Text(arabicWords[check.wordIndex])
                        .font(QuranTypography.arabic(script, size: 22))
                        .foregroundStyle(NoorTheme.text)
                } else {
                    Text(L10n.text(.tajweedChecksWord, "\(check.wordIndex + 1)"))
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(NoorTheme.text)
                }

                Spacer(minLength: 8)

                if !check.isValidated {
                    Text(L10n.text(.tajweedChecksNotValidated))
                        .font(.caption2.weight(.medium))
                        .foregroundStyle(NoorTheme.warn)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(NoorTheme.warn.opacity(0.14), in: Capsule())
                }
            }

            Text(formatter.line(for: check))
                .font(.body)
                .foregroundStyle(NoorTheme.text)

            if check.category == .tajweed, let ruleName = localizedRuleName(for: check) {
                Text(ruleName)
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(NoorTheme.accent)
            }

            if check.category == .tajweed, let citation = check.citation {
                DisclosureGroup(L10n.text(.tajweedChecksCitationTitle)) {
                    citationDetails(citation)
                }
                .font(.caption.weight(.medium))
                .foregroundStyle(NoorTheme.muted)
                .padding(.top, 2)
            }
        }
        .padding(.vertical, 4)
    }

    private func citationDetails(_ citation: RuleCitation) -> some View {
        let isArabic = L10n.activeLanguageCode() == "ar"
        let workTitle: String? = {
            if isArabic, let ar = citation.workAr, !ar.isEmpty { return ar }
            return citation.work ?? citation.workAr
        }()

        return VStack(alignment: .leading, spacing: 4) {
            if let workTitle, !workTitle.isEmpty {
                Text(workTitle)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(NoorTheme.text)
            }
            if let author = citation.author, !author.isEmpty {
                Text(author)
                    .font(.caption)
                    .foregroundStyle(NoorTheme.muted)
            }
            if let edition = citation.edition, !edition.isEmpty {
                Text(edition)
                    .font(.caption)
                    .foregroundStyle(NoorTheme.muted)
            }

            let location = [
                citation.volume.flatMap { $0.isEmpty ? nil : "vol. \($0)" },
                citation.page.flatMap { $0.isEmpty ? nil : "p. \($0)" },
            ].compactMap { $0 }.joined(separator: ", ")
            if !location.isEmpty {
                Text(location)
                    .font(.caption)
                    .foregroundStyle(NoorTheme.muted)
            }

            if let bayt = citation.bayt, !bayt.isEmpty {
                Text(bayt)
                    .font(.caption)
                    .foregroundStyle(NoorTheme.text)
                    .padding(.top, 2)
            }
            if let excerpt = citation.excerpt, !excerpt.isEmpty {
                Text(excerpt)
                    .font(.caption)
                    .foregroundStyle(NoorTheme.text)
                    .padding(.top, 2)
            }
            if let url = citation.url {
                Link(url.absoluteString, destination: url)
                    .font(.caption)
                    .foregroundStyle(NoorTheme.accent)
            }
            if let statusText = citationStatusText(citation.status) {
                Text(statusText)
                    .font(.caption2)
                    .foregroundStyle(NoorTheme.muted)
                    .padding(.top, 2)
            }
        }
        .padding(.top, 4)
    }

    private func categoryTitle(_ category: CheckCategory) -> String {
        switch category {
        case .letters:
            return L10n.text(.tajweedChecksCategoriesLetters)
        case .harakat:
            return L10n.text(.tajweedChecksCategoriesHarakat)
        case .vowelLength:
            return L10n.text(.tajweedChecksCategoriesVowelLength)
        case .tajweed:
            return L10n.text(.tajweedChecksCategoriesTajweed)
        }
    }

    private func localizedRuleName(for check: RecitationCheck) -> String? {
        if L10n.activeLanguageCode() == "ar" {
            if let ar = check.ruleNameAr, !ar.isEmpty { return ar }
            return check.ruleNameEn
        }
        if let en = check.ruleNameEn, !en.isEmpty { return en }
        return check.ruleNameAr
    }

    private func citationStatusText(_ status: String) -> String? {
        switch status {
        case "quoted":
            return L10n.text(.tajweedChecksCitationStatusQuoted)
        case "bayt":
            return L10n.text(.tajweedChecksCitationStatusBayt)
        case "on_cited_page":
            return L10n.text(.tajweedChecksCitationStatusOnCitedPage)
        case "located":
            return L10n.text(.tajweedChecksCitationStatusLocated)
        default:
            return nil
        }
    }
}

#Preview("Light") {
    TajweedChecksSheet(
        checks: MockPronunciationEngine.sampleChecks,
        tokens: MockPronunciationEngine.sampleTokens
    )
}

#Preview("Dark") {
    TajweedChecksSheet(
        checks: MockPronunciationEngine.sampleChecks,
        tokens: MockPronunciationEngine.sampleTokens
    )
    .preferredColorScheme(.dark)
}

#Preview("Arabic RTL") {
    TajweedChecksSheet(
        checks: MockPronunciationEngine.sampleChecks,
        tokens: MockPronunciationEngine.sampleTokens
    )
    .environment(\.layoutDirection, .rightToLeft)
}

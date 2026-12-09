import NoorData
import NoorDesign
import NoorI18n
import NoorModel
import SwiftUI

/// Learn tab: quick launch into Read with AI, Memorize, Read, Ramadan Plan,
/// and structured Arabic/Tajweed lesson tracks (matching the web's Learn tab).
public struct LearnView: View {
    private let catalog: any SurahCatalog
    private let onOpenReader: (ReaderDestination) -> Void
    private let onOpenRamadan: () -> Void
    @State private var quickSurah: Int = 1

    public init(
        catalog: any SurahCatalog,
        onOpenReader: @escaping (ReaderDestination) -> Void,
        onOpenRamadan: @escaping () -> Void
    ) {
        self.catalog = catalog
        self.onOpenReader = onOpenReader
        self.onOpenRamadan = onOpenRamadan
    }

    public var body: some View {
        List {
            Section {
                VStack(alignment: .leading, spacing: 6) {
                    Text(L10n.text(.practiceSubtitle))
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                .listRowBackground(Color.clear)
                .listRowInsets(EdgeInsets(top: 4, leading: 4, bottom: 4, trailing: 4))
            }

            Section(L10n.text(.practiceModesTitle)) {
                modeCard(
                    icon: "waveform.badge.mic",
                    title: L10n.text(.readerModesAi),
                    subtitle: L10n.text(.practiceReadWithAiBody),
                    accent: NoorTheme.accent
                ) {
                    onOpenReader(ReaderDestination(surahNumber: quickSurah, mode: .ai))
                }

                modeCard(
                    icon: "brain.head.profile",
                    title: L10n.text(.practiceMemorizeTitle),
                    subtitle: L10n.text(.practiceMemorizeBody),
                    accent: NoorTheme.gold
                ) {
                    onOpenReader(ReaderDestination(surahNumber: quickSurah, mode: .memorize))
                }

                modeCard(
                    icon: "book.pages",
                    title: L10n.text(.readerModesRead),
                    subtitle: L10n.text(.readerHintsRead),
                    accent: NoorTheme.accent
                ) {
                    onOpenReader(ReaderDestination(surahNumber: quickSurah, mode: .read))
                }
            }

            Section {
                Button(action: onOpenRamadan) {
                    HStack(spacing: 14) {
                        Image(systemName: "moon.stars.fill")
                            .font(.title2)
                            .foregroundStyle(NoorTheme.onAccent)
                            .frame(width: 44, height: 44)
                            .background(NoorTheme.accent, in: RoundedRectangle(cornerRadius: 12))

                        VStack(alignment: .leading, spacing: 2) {
                            Text(L10n.text(.ramadanTitle))
                                .font(.headline)
                                .foregroundStyle(NoorTheme.text)
                            Text(L10n.text(.ramadanPrepare))
                                .font(.caption)
                                .foregroundStyle(NoorTheme.muted)
                                .lineLimit(2)
                        }
                        Spacer()
                        Image(systemName: "chevron.forward")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(NoorTheme.muted)
                    }
                    .padding(12)
                    .background(NoorTheme.pastelWash, in: RoundedRectangle(cornerRadius: 14))
                }
                .listRowBackground(Color.clear)
                .listRowInsets(EdgeInsets(top: 4, leading: 0, bottom: 4, trailing: 0))
            }

            Section(L10n.text(.learnLessonsTitle)) {
                lessonRow(
                    icon: "character.textbox",
                    title: L10n.text(.learnLessonsLettersTitle),
                    bodyText: L10n.text(.learnLessonsLettersBody)
                )
                lessonRow(
                    icon: "music.note.list",
                    title: L10n.text(.learnLessonsTajweedTitle),
                    bodyText: L10n.text(.learnLessonsTajweedBody)
                )
                lessonRow(
                    icon: "text.book.closed",
                    title: L10n.text(.learnLessonsVocabularyTitle),
                    bodyText: L10n.text(.learnLessonsVocabularyBody)
                )
                lessonRow(
                    icon: "list.bullet.rectangle",
                    title: L10n.text(.learnLessonsGrammarTitle),
                    bodyText: L10n.text(.learnLessonsGrammarBody)
                )
            }

            Section {
                Label(L10n.text(.practicePrivacyNote), systemImage: "lock.shield")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle(L10n.text(.tabsLearn))
    }

    private func modeCard(
        icon: String,
        title: String,
        subtitle: String,
        accent: Color,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            HStack(spacing: 14) {
                Image(systemName: icon)
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(accent)
                    .frame(width: 42, height: 42)
                    .background(accent.opacity(0.14), in: RoundedRectangle(cornerRadius: 11))

                VStack(alignment: .leading, spacing: 3) {
                    Text(title)
                        .font(.headline)
                        .foregroundStyle(.primary)
                    Text(subtitle)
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

    private func lessonRow(icon: String, title: String, bodyText: String) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.body)
                .foregroundStyle(NoorTheme.accent)
                .frame(width: 32, height: 32)
                .background(NoorTheme.subtleTint, in: RoundedRectangle(cornerRadius: 8))

            VStack(alignment: .leading, spacing: 2) {
                HStack {
                    Text(title).font(.subheadline.weight(.semibold))
                    Spacer()
                    Text(L10n.text(.learnComingSoon))
                        .font(.caption2.weight(.medium))
                        .foregroundStyle(.secondary)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 2)
                        .background(NoorTheme.groupedBackground, in: Capsule())
                }
                Text(bodyText)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
            }
        }
        .padding(.vertical, 2)
    }
}

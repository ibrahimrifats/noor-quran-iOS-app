import NoorData
import NoorDesign
import NoorI18n
import NoorModel
import SwiftUI

/// Native Apple-HIG sheet displaying verified tafseer paragraphs as plain text (Task 008).
public struct TafseerSheet: View {
    public let surah: Surah
    public let ayahNumber: Int
    public let languageCode: String
    public let reader: any TafseerReader

    @State private var phase: Phase = .loading
    @Environment(\.dismiss) private var dismiss

    private enum Phase {
        case loading
        case ready(Tafseer)
        case empty
        case failed
    }

    public init(surah: Surah, ayahNumber: Int, languageCode: String, reader: any TafseerReader) {
        self.surah = surah
        self.ayahNumber = ayahNumber
        self.languageCode = languageCode
        self.reader = reader
    }

    public var body: some View {
        NavigationStack {
            Group {
                switch phase {
                case .loading:
                    VStack(spacing: 12) {
                        ProgressView()
                        Text(L10n.text(.tafseerLoading))
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                case let .ready(tafseer):
                    ScrollView {
                        VStack(alignment: .leading, spacing: 16) {
                            VStack(alignment: .leading, spacing: 4) {
                                Text("\(surah.nameTransliterated) · \(surah.number):\(tafseer.ayahFrom == tafseer.ayahTo ? "\(tafseer.ayahFrom)" : "\(tafseer.ayahFrom)-\(tafseer.ayahTo)")")
                                    .font(.caption.weight(.semibold).monospacedDigit())
                                    .foregroundStyle(NoorTheme.accent)
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 4)
                                    .background(NoorTheme.subtleTint, in: Capsule())

                                Text(tafseer.sourceName)
                                    .font(.title3.bold())
                                    .padding(.top, 4)

                                if let desc = tafseer.sourceDescription, !desc.isEmpty {
                                    Text(desc)
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                            }

                            Divider()

                            ForEach(Array(tafseer.paragraphs.enumerated()), id: \.offset) { _, paragraph in
                                Text(paragraph)
                                    .font(.body)
                                    .lineSpacing(6)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                            }
                        }
                        .padding(20)
                    }
                case .empty:
                    ContentUnavailableView(
                        L10n.text(.tafseerComingSoonTitle),
                        systemImage: "book.closed",
                        description: Text(L10n.text(.tafseerComingSoonBody))
                    )
                case .failed:
                    ContentUnavailableView {
                        Label(L10n.text(.tafseerLoadFailed), systemImage: "wifi.slash")
                    } description: {
                        Text(L10n.text(.offlineReader))
                    } actions: {
                        Button(L10n.text(.tafseerRetry)) {
                            Task { await load() }
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(NoorTheme.accent)
                    }
                }
            }
            .navigationTitle(L10n.text(.tafseerTitle))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(L10n.text(.tafseerClose)) { dismiss() }
                }
            }
            .task(id: "\(surah.number):\(ayahNumber):\(languageCode)") {
                await load()
            }
        }
        .tint(NoorTheme.accent)
    }

    private func load() async {
        phase = .loading
        do {
            if let entry = try await reader.forAyah(surah: surah, ayah: ayahNumber, languageCode: languageCode) {
                phase = .ready(entry)
            } else {
                phase = .empty
            }
        } catch {
            phase = .failed
        }
    }
}

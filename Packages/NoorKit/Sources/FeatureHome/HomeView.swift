import NoorDesign
import NoorI18n
import NoorModel
import SwiftUI

public struct HomeView: View {
    @State private var model: HomeViewModel

    public init(model: HomeViewModel) {
        _model = State(initialValue: model)
    }

    public var body: some View {
        List {
            header
                .listRowBackground(Color.clear)
            ForEach(model.surahs) { SurahRow(surah: $0) }
        }
        .task { await model.load() }
    }

    private var header: some View {
        VStack(spacing: 8) {
            Text(L10n.text(.brandName)).font(.largeTitle.bold())
            Text(L10n.text(.brandTagline))
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 16)
    }
}

private struct SurahRow: View {
    let surah: Surah

    var body: some View {
        HStack(spacing: 16) {
            Text(surah.number, format: .number).font(.headline).monospacedDigit()
            VStack(alignment: .leading) {
                Text(surah.nameTransliterated).font(.headline)
                Text("\(surah.ayahCount.formatted()) \(L10n.text(.surahsAyatUnit))")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Text(surah.nameArabic).font(.title2)
        }
    }
}

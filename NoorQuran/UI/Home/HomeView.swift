import SwiftUI

struct HomeView: View {
    var catalog: any SurahCatalog = Services.surahs
    @State private var surahs: [Surah] = []

    var body: some View {
        NavigationStack {
            List {
                header
                    .listRowBackground(Color.clear)
                ForEach(surahs) { SurahRow(surah: $0) }
            }
            .task { surahs = await catalog.list() }
        }
    }

    private var header: some View {
        VStack(spacing: 8) {
            Image("NoorLogo")
                .resizable()
                .frame(width: 96, height: 96)
                .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
                .accessibilityHidden(true)
            Text("Noor").font(.largeTitle.bold())
            Text("Read the Quran and practise your recitation")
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
            Text("\(surah.number)").font(.headline).monospacedDigit()
            VStack(alignment: .leading) {
                Text(surah.nameTransliterated).font(.headline)
                Text("\(surah.ayahCount) ayat").font(.caption).foregroundStyle(.secondary)
            }
            Spacer()
            Text(surah.nameArabic).font(.title2)
        }
    }
}

#Preview {
    HomeView()
}

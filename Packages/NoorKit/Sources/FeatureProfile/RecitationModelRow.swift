import Foundation
import NoorDesign
import NoorI18n
import NoorRecitation
import Observation
import SwiftUI

/// State of the "AI recitation model" row, as the web's offline settings
/// (offline-settings.tsx): Download when the model is not on the device,
/// its size and Delete when it is.
@Observable
@MainActor
public final class RecitationModelRowModel {
    public enum Phase: Equatable {
        case checking
        case notDownloaded
        case downloading(Double)
        case downloaded(bytes: Int64)
        case failed
    }

    public private(set) var phase: Phase = .checking
    private let storage: any RecitationModelStorage

    public init(storage: any RecitationModelStorage) {
        self.storage = storage
    }

    public func refresh() async {
        // Never interrupt a download in progress with a disk check.
        if case .downloading = phase { return }
        let bytes = await storage.installedBytes()
        phase = bytes > 0 ? .downloaded(bytes: bytes) : .notDownloaded
    }

    public func download() async {
        if case .downloading = phase { return }
        phase = .downloading(0)
        do {
            try await storage.download { [weak self] fraction in
                guard let self, case .downloading = self.phase else { return }
                self.phase = .downloading(fraction)
            }
            phase = .checking
            await refresh()
        } catch {
            phase = .failed
        }
    }

    public func remove() async {
        do {
            try await storage.remove()
        } catch {
            phase = .failed
            return
        }
        await refresh()
    }
}

struct RecitationModelRow: View {
    @State var model: RecitationModelRowModel
    @State private var confirmDelete = false

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: "cpu")
                .foregroundStyle(NoorTheme.accent)
                .frame(width: 28)
            VStack(alignment: .leading, spacing: 2) {
                Text(L10n.text(.downloadsModel))
                Text(detail)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .monospacedDigit()
            }
            Spacer(minLength: 8)
            action
        }
        .padding(.vertical, 2)
        .task { await model.refresh() }
        .confirmationDialog(
            L10n.text(.downloadsDeleteModelTitle),
            isPresented: $confirmDelete,
            titleVisibility: .visible
        ) {
            Button(L10n.text(.downloadsDelete), role: .destructive) {
                Task { await model.remove() }
            }
            Button(L10n.text(.downloadsCancel), role: .cancel) {}
        } message: {
            Text(L10n.text(.downloadsDeleteModelBody))
        }
    }

    private var detail: String {
        switch model.phase {
        case .checking:
            return L10n.text(.downloadsModelBody)
        case .notDownloaded:
            return L10n.text(.downloadsModelNotDownloaded)
        case let .downloading(fraction):
            return L10n.text(.downloadsDownloading, String(Int((fraction * 100).rounded())))
        case let .downloaded(bytes):
            let size = ByteCountFormatter.string(fromByteCount: bytes, countStyle: .file)
            return "\(L10n.text(.downloadsModelBody)) \(L10n.text(.downloadsAbout, size))"
        case .failed:
            return L10n.text(.downloadsFailed)
        }
    }

    @ViewBuilder
    private var action: some View {
        switch model.phase {
        case .checking:
            ProgressView()
        case .downloading:
            ProgressView()
        case .downloaded:
            Button(L10n.text(.downloadsDelete), role: .destructive) {
                confirmDelete = true
            }
            .buttonStyle(.bordered)
        case .notDownloaded, .failed:
            Button(L10n.text(.downloadsDownload)) {
                Task { await model.download() }
            }
            .buttonStyle(.borderedProminent)
            .tint(NoorTheme.accent)
        }
    }
}

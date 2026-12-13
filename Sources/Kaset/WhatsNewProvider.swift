import Foundation

@MainActor
enum WhatsNewProvider {
    static func localNotes(
        for version: WhatsNew.Version = .current(),
        store: WhatsNewVersionStore = WhatsNewVersionStore(),
        respectingPresentedVersions: Bool = true
    ) -> WhatsNew? {
        guard !respectingPresentedVersions || !store.hasPresented(version) else { return nil }
        let url = PackageResourceLookup.localizationBundle?.url(forResource: "WhatsNew", withExtension: "md")
            ?? Bundle.main.url(forResource: "WhatsNew", withExtension: "md")
        guard let url, let notes = try? String(contentsOf: url, encoding: .utf8), !notes.isEmpty else { return nil }
        return WhatsNew(version: version, notes: notes)
    }
}

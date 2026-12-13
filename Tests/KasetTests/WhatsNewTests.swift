import Foundation
import Testing
@testable import Kaset

@Suite(.serialized, .tags(.service))
struct WhatsNewTests {
    private let defaults = UserDefaults(suiteName: "com.kaset.test.WhatsNew") ?? .standard

    init() {
        self.defaults.removePersistentDomain(forName: "com.kaset.test.WhatsNew")
    }

    @Test("Versions parse components, keep suffixes, and compare by value", arguments: [
        ("1.2.3", [1, 2, 3], "1.2.3"), ("1.0.0-beta.1", [1, 0, 0], "1.0.0-beta.1"), ("0.0.0-dev.abc123", [0, 0, 0], "0.0.0-dev.abc123"),
        ("2.5", [2, 5, 0], "2.5.0"), ("3", [3, 0, 0], "3.0.0"), ("", [0, 0, 0], "0.0.0"),
    ])
    func versionParsing(input: String, components: [Int], description: String) {
        let version = WhatsNew.Version(input)
        #expect([version.major, version.minor, version.patch] == components)
        #expect(version.description == description)
        #expect(version == WhatsNew.Version(description))
    }

    @Test("The store tracks presented versions independently, including prereleases")
    func store() {
        let store = WhatsNewVersionStore(defaults: self.defaults)
        store.markPresented("1.0.0-beta.1")
        store.markPresented("1.0.0")
        #expect(store.hasPresented("1.0.0") && store.hasPresented("1.0.0-beta.1"))
        #expect(!store.hasPresented("1.0.1"))
    }

    @Test("Bundled release notes can be reopened after dismissal without a network client")
    @MainActor
    func localNotes() throws {
        let version: WhatsNew.Version = "1.2.3"
        let store = WhatsNewVersionStore(defaults: self.defaults)
        let notes = try #require(WhatsNewProvider.localNotes(for: version, store: store))
        #expect(notes.version == version)
        #expect(notes.notes.contains("Lyrics come from YouTube Music"))
        store.markPresented(version)
        #expect(WhatsNewProvider.localNotes(for: version, store: store) == nil)
        #expect(WhatsNewProvider.localNotes(for: version, store: store, respectingPresentedVersions: false)?.notes == notes.notes)
    }

    @Test("Release notes parse into headings, paragraphs, lists, and code, skipping comments and breaks")
    func markdownBlocks() {
        let markdown = "# Title\n<!-- hidden\nstill hidden -->\nFirst line\nsecond line\n\n- one\n2. two\n---\n<br>\n```\nlet x = 1\n```"
        #expect(MarkdownBlock.parse(markdown) == [
            .heading(level: 1, text: "Title"), .paragraph("First line second line"), .list(["one", "two"]), .code("let x = 1"),
        ])
    }
}

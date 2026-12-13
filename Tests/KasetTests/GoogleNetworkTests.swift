import Foundation
import Testing
import WebKit
@testable import Kaset

struct GoogleNetworkTests {
    @Test(arguments: [
        ("https://accounts.google.com/ServiceLogin", true),
        ("https://music.youtube.com/", true),
        ("https://i.ytimg.com:443/thumbnail.jpg", true),
        ("https://rr1.googlevideo.com/videoplayback", true),
        ("https://yt3.googleusercontent.com/avatar", true),
        ("https://unlisted.googleapis.com/", false),
        ("https://music.youtube.com.example.invalid/", false),
        ("https://notyoutube.com/", false),
        ("https://example.invalid@music.youtube.com/", false),
        ("https://music.youtube.com:444/", false),
        ("http://music.youtube.com/", false),
        ("https://127.0.0.1/", false),
        ("wss://music.youtube.com/", false),
    ])
    @MainActor
    func nativeAndWebResourceRulesAgree(value: String, allowed: Bool) throws {
        let url = try #require(URL(string: value))
        #expect(GoogleNetwork.allows(url) == allowed)

        let json = Data(try GoogleWebContent.encodedRules().utf8)
        let rules = try JSONDecoder().decode([[String: [String: String]]].self, from: json)
        var blocked = false
        for rule in rules {
            let pattern = try #require(rule["trigger"]?["url-filter"])
            if value.range(of: pattern, options: [.regularExpression, .caseInsensitive]) != nil {
                blocked = rule["action"]?["type"] == "block"
            }
        }
        #expect(blocked == !allowed)
    }

    @Test @MainActor
    func webKitCompilesTheResourceRules() async throws {
        let folder = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString, directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: false)
        defer { try? FileManager.default.removeItem(at: folder) }
        let store = try #require(WKContentRuleListStore(url: folder))
        let policy: WKContentRuleList? = try await store.compileContentRuleList(
            forIdentifier: "TestGoogleNetwork",
            encodedContentRuleList: GoogleWebContent.encodedRules()
        )
        #expect(policy?.identifier == "TestGoogleNetwork")
    }

    @Test func authenticatedRedirectsStayOnTheirOriginalHost() {
        let origin = URL(string: "https://music.youtube.com/youtubei/v1/browse")
        let sameHost = URL(string: "https://music.youtube.com:443/other")
        let googleCDN = URL(string: "https://i.ytimg.com/thumbnail.jpg")
        let thirdParty = URL(string: "https://example.invalid/")

        #expect(GoogleNetwork.allowsRedirect(from: origin, to: sameHost, requiresSameOrigin: true))
        #expect(!GoogleNetwork.allowsRedirect(from: origin, to: googleCDN, requiresSameOrigin: true))
        #expect(GoogleNetwork.allowsRedirect(from: origin, to: googleCDN, requiresSameOrigin: false))
        #expect(!GoogleNetwork.allowsRedirect(from: origin, to: thirdParty, requiresSameOrigin: false))
        #expect(!GoogleNetwork.allowsSignIn(googleCDN))
    }
}

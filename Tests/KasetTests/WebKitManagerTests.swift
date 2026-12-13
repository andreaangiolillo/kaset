import Foundation
import Testing
import WebKit
@testable import Kaset

@Suite(.serialized, .tags(.service))
@MainActor
struct WebKitManagerTests {
    var webKitManager: WebKitManager

    init() {
        self.webKitManager = WebKitManager.makeTestInstance()
    }

    @Test("Test instance uses non-persistent data store")
    func instanceUsesNonPersistentDataStore() {
        #expect(self.webKitManager.dataStore.isPersistent == false)
    }

    @Test("Create WebView configuration")
    func createWebViewConfiguration() {
        let configuration = self.webKitManager.createWebViewConfiguration()
        #expect(configuration.websiteDataStore === self.webKitManager.dataStore)
        #expect(!configuration.allowsAirPlayForMediaPlayback)
    }

    @Test("Session switch WebView configuration excludes extensions")
    func createSessionSwitchWebViewConfiguration() {
        let configuration = self.webKitManager.createSessionSwitchWebViewConfiguration()
        #expect(configuration.websiteDataStore === self.webKitManager.dataStore)

        #if compiler(>=5.9)
            if #available(macOS 14.0, *) {
                #expect(configuration.webExtensionController == nil)
            }
        #endif
    }

    @Test("Origin constant")
    func originConstant() {
        #expect(WebKitManager.origin == "https://music.youtube.com")
    }
}

import Foundation
import os
import WebKit

@MainActor
@Observable
final class WebKitManager: NSObject, WebKitManagerProtocol {
    struct AuthMaterial: Equatable {
        let cookieHeader: String?
        let sapisid: String?
        let totalCookieCount: Int
        let domainCookieCount: Int
    }

    static let shared = WebKitManager(
        dataStore: .default(),
        credentialStore: UITestConfig.isRunningUnitTests ? .inMemory() : .live,
        isAppInstance: !UITestConfig.isRunningUnitTests
    )

    static let origin = "https://music.youtube.com"
    static let userAgent = "Mozilla/5.0 (Macintosh; Intel Mac OS X 14_0) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.0 Safari/605.1.15"

    let dataStore: WKWebsiteDataStore

    private(set) var cookiesDidChange: Date = .distantPast

    @ObservationIgnored let cookieJar: AuthCookieJar
    private let logger = DiagnosticsLogger.webKit

    static func makeTestInstance(credentialStore: CredentialStore = .inMemory()) -> WebKitManager {
        WebKitManager(dataStore: .nonPersistent(), credentialStore: credentialStore, isAppInstance: false)
    }

    private init(dataStore: WKWebsiteDataStore, credentialStore: CredentialStore, isAppInstance: Bool) {
        self.dataStore = dataStore
        self.cookieJar = AuthCookieJar(dataStore: dataStore, store: credentialStore)
        super.init()
        dataStore.httpCookieStore.add(self)
        if isAppInstance {
            self.cookieJar.startRestore()
        }
    }

    func getSAPISID() async -> String? {
        await AuthCookies.sapisid(in: self.cookieJar.allCookies())
    }

    func authMaterial(for domain: String) async -> AuthMaterial {
        await Self.authMaterial(from: self.cookieJar.allCookies(), domain: domain)
    }

    nonisolated static func authMaterial(from cookies: [HTTPCookie], domain: String, now: Date = Date()) -> AuthMaterial {
        let domainCookies = AuthCookies.cookies(cookies, matching: domain)
        return AuthMaterial(
            cookieHeader: domainCookies.isEmpty ? nil : HTTPCookie.requestHeaderFields(with: domainCookies)["Cookie"],
            sapisid: AuthCookies.sapisid(in: domainCookies, now: now),
            totalCookieCount: cookies.count,
            domainCookieCount: domainCookies.count
        )
    }

    func waitForInitialCookieRestore() async -> CookieRestoreResult {
        await self.cookieJar.waitForRestore()
    }

    func invalidateAuthCookieRestoration() async -> Bool {
        await self.cookieJar.invalidateRestoration()
    }

    func clearAllData() async -> Bool {
        defer { self.cookiesDidChange = Date() }
        return await self.cookieJar.clearAll()
    }

    func beginLogin(clearingSession: Bool) async -> Bool {
        await self.cookieJar.beginLogin(clearingSession: clearingSession)
    }

    func readyLoginSession() async -> String? {
        await self.cookieJar.readyLoginSession()
    }

    func commitLogin() async -> String? {
        await self.cookieJar.commitLogin()
    }

    func cancelLogin() async -> Bool {
        await self.cookieJar.cancelLogin()
    }

    func switchSessionIdentity(to signinURL: URL, expectedBrandId: String?) async throws {
        self.logger.info("Switching session identity (expecting \(expectedBrandId ?? "primary"))")
        try await SessionIdentitySwitch.perform(
            to: signinURL,
            expectedBrandId: expectedBrandId,
            configuration: self.createSessionSwitchWebViewConfiguration()
        )
    }

    func createWebViewConfiguration(websiteDataStore: WKWebsiteDataStore? = nil) -> WKWebViewConfiguration {
        let configuration = WKWebViewConfiguration()
        configuration.websiteDataStore = websiteDataStore ?? self.dataStore
        configuration.preferences.isElementFullscreenEnabled = true
        configuration.mediaTypesRequiringUserActionForPlayback = []
        configuration.allowsAirPlayForMediaPlayback = false
        return configuration
    }

    func createSessionSwitchWebViewConfiguration() -> WKWebViewConfiguration {
        let configuration = WKWebViewConfiguration()
        configuration.websiteDataStore = self.dataStore
        configuration.userContentController.addUserScript(LoginPasskeySuppression.makeUserScript())
        return configuration
    }
}

extension WebKitManager: WKHTTPCookieStoreObserver {
    nonisolated func cookiesDidChange(in _: WKHTTPCookieStore) {
        Task { @MainActor in
            self.cookiesDidChange = Date()
            self.cookieJar.cookiesChanged()
        }
    }
}

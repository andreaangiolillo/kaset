import WebKit

@MainActor
final class GoogleWebContent {
    static let shared = GoogleWebContent()

    private var ruleList: WKContentRuleList?
    private let protectedControllers = NSHashTable<WKUserContentController>.weakObjects()

    private init() {}

    func prepare() async throws {
        guard self.ruleList == nil else { return }
        guard let store = WKContentRuleListStore.default() else { throw URLError(.cannotLoadFromNetwork) }
        let rules = try Self.encodedRules()
        let compiled: WKContentRuleList? = try await store.compileContentRuleList(forIdentifier: "KasetGoogleNetwork", encodedContentRuleList: rules)
        guard let compiled else { throw URLError(.cannotLoadFromNetwork) }
        self.ruleList = compiled
    }

    func protect(_ controller: WKUserContentController) -> Bool {
        guard let ruleList else { return false }
        if !self.protectedControllers.contains(controller) {
            controller.add(ruleList)
            self.protectedControllers.add(controller)
        }
        return true
    }

    func allowsNavigation(_ url: URL?, in webView: WKWebView, mainFrame: Bool) -> Bool {
        guard self.protectedControllers.contains(webView.configuration.userContentController) else { return false }
        if GoogleNetwork.allows(url) { return true }
        guard !mainFrame, let url else { return false }
        return ["about", "blob", "data"].contains(url.scheme?.lowercased() ?? "")
    }

    static func encodedRules() throws -> String {
        var rules = [Rule(filter: "^[a-z][a-z0-9+.-]*://", action: "block")]
        let domains = GoogleNetwork.exactHosts + GoogleNetwork.firstPartyDomains
        let hosts = domains.map { $0.replacingOccurrences(of: ".", with: "\\.") }
        let subdomains = GoogleNetwork.firstPartyDomains.map { "[a-z0-9.-]+\\." + $0.replacingOccurrences(of: ".", with: "\\.") }
        for host in hosts + subdomains {
            rules.append(Rule(filter: "^https://\(host)/", action: "ignore-previous-rules"))
            rules.append(Rule(filter: "^https://\(host):443/", action: "ignore-previous-rules"))
        }
        return String(decoding: try JSONEncoder().encode(rules), as: UTF8.self)
    }

    private struct Rule: Encodable {
        let trigger: [String: String]
        let action: [String: String]

        init(filter: String, action: String) {
            self.trigger = ["url-filter": filter]
            self.action = ["type": action]
        }
    }
}

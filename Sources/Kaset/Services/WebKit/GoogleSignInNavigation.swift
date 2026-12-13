import WebKit

@MainActor
enum GoogleSignInNavigation {
    static func allows(_ action: WKNavigationAction, in webView: WKWebView) -> Bool {
        guard let frame = action.targetFrame else { return false }
        return Self.allows(action.request.url, in: webView, mainFrame: frame.isMainFrame)
    }

    static func allows(_ response: WKNavigationResponse, in webView: WKWebView) -> Bool {
        Self.allows(response.response.url, in: webView, mainFrame: response.isForMainFrame)
    }

    private static func allows(_ url: URL?, in webView: WKWebView, mainFrame: Bool) -> Bool {
        GoogleWebContent.shared.allowsNavigation(url, in: webView, mainFrame: mainFrame)
            && (!mainFrame || GoogleNetwork.allowsSignIn(url))
    }
}

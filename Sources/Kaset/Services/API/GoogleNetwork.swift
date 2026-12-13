import Foundation

enum GoogleNetwork {
    static let firstPartyDomains = ["youtube.com", "googlevideo.com", "ytimg.com", "ggpht.com", "gstatic.com"]
    static let exactHosts = [
        "accounts.google.com", "apis.google.com", "consent.google.com", "myactivity.google.com", "www.google.com",
        "fonts.googleapis.com", "jnn-pa.googleapis.com", "youtubei.googleapis.com",
        "lh3.googleusercontent.com", "lh4.googleusercontent.com", "lh5.googleusercontent.com", "lh6.googleusercontent.com",
        "yt3.googleusercontent.com", "www.youtube-nocookie.com",
    ]
    private static let signInHosts: Set<String> = [
        "accounts.google.com", "accounts.youtube.com", "consent.google.com", "consent.youtube.com", "music.youtube.com", "www.youtube.com", "www.google.com",
    ]

    static func allows(_ url: URL?) -> Bool {
        guard let host = Self.httpsHost(url) else { return false }
        return Self.exactHosts.contains(host) || Self.firstPartyDomains.contains { host == $0 || host.hasSuffix(".\($0)") }
    }

    static func allowsSignIn(_ url: URL?) -> Bool {
        Self.httpsHost(url).map(Self.signInHosts.contains) == true
    }

    static func isMusic(_ url: URL?) -> Bool {
        Self.httpsHost(url) == "music.youtube.com"
    }

    static func httpsHost(_ url: URL?) -> String? {
        guard let url, url.scheme?.lowercased() == "https", url.user == nil, url.password == nil, url.port == nil || url.port == 443 else { return nil }
        return url.host?.lowercased()
    }

    static func allowsRedirect(from origin: URL?, to target: URL?, requiresSameOrigin: Bool) -> Bool {
        Self.allows(origin) && Self.allows(target) && (!requiresSameOrigin || Self.httpsHost(origin) == Self.httpsHost(target))
    }
}

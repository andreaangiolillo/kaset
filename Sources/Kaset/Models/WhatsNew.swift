import Foundation

struct WhatsNew: Identifiable {
    struct Version: Hashable, CustomStringConvertible, ExpressibleByStringLiteral {
        let major: Int
        let minor: Int
        let patch: Int
        let suffix: String

        init(_ string: String) {
            let match = string.trimmingCharacters(in: .whitespacesAndNewlines).firstMatch(of: /^(\d+)(?:\.(\d+))?(?:\.(\d+))?(.*)$/)
            self.major = match.flatMap { Int($0.1) } ?? 0
            self.minor = match.flatMap { $0.2.flatMap { Int($0) } } ?? 0
            self.patch = match.flatMap { $0.3.flatMap { Int($0) } } ?? 0
            self.suffix = match.map { String($0.4) } ?? ""
        }

        init(stringLiteral value: String) {
            self.init(value)
        }

        static func current(in bundle: Bundle = .main) -> Version {
            Version(bundle.infoDictionary?["CFBundleShortVersionString"] as? String ?? "0.0.0")
        }

        var description: String {
            "\(self.major).\(self.minor).\(self.patch)\(self.suffix)"
        }
    }

    let version: Version
    let notes: String

    var id: Version {
        self.version
    }
}

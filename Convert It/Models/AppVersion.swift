import Foundation

/// Dotted numeric version ("1.3.0", "1.10") compared component by component.
/// Missing trailing components count as zero, so "1.3" == "1.3.0".
struct AppVersion: Comparable, CustomStringConvertible {
    let components: [Int]

    init?(_ string: String) {
        let trimmed = string.trimmingCharacters(in: .whitespacesAndNewlines)
        let parts = trimmed.split(separator: ".", omittingEmptySubsequences: false)
        guard !parts.isEmpty else { return nil }
        var values: [Int] = []
        for part in parts {
            guard let value = Int(part), value >= 0 else { return nil }
            values.append(value)
        }
        components = values
    }

    var description: String { components.map(String.init).joined(separator: ".") }

    static func < (lhs: AppVersion, rhs: AppVersion) -> Bool {
        let count = max(lhs.components.count, rhs.components.count)
        for index in 0..<count {
            let l = index < lhs.components.count ? lhs.components[index] : 0
            let r = index < rhs.components.count ? rhs.components[index] : 0
            if l != r { return l < r }
        }
        return false
    }

    static func == (lhs: AppVersion, rhs: AppVersion) -> Bool {
        !(lhs < rhs) && !(rhs < lhs)
    }
}

/// The release feed published at convertitapp.com/version.json.
struct ReleaseInfo: Decodable, Equatable {
    let version: String
    let build: Int?
    let downloadURL: URL
    let releaseNotesURL: URL?
    let minimumSystemVersion: String?

    static let trustedHosts: Set<String> = ["convertitapp.com", "www.convertitapp.com"]

    /// Only follow HTTPS links back to our own site, so a tampered or
    /// misconfigured feed can't send users somewhere else.
    static func isTrusted(_ url: URL) -> Bool {
        url.scheme == "https" && trustedHosts.contains(url.host?.lowercased() ?? "")
    }

    enum Evaluation: Equatable {
        case upToDate
        case available(ReleaseInfo)
        /// Newer version exists but needs a newer macOS than this Mac runs.
        case requiresNewerSystem(ReleaseInfo, minimum: String)
        case invalidFeed
    }

    /// Decide what a fetched feed means for the running app.
    static func evaluate(
        feed data: Data,
        currentVersion: String,
        systemVersion: OperatingSystemVersion
    ) -> Evaluation {
        guard
            let release = try? JSONDecoder().decode(ReleaseInfo.self, from: data),
            let latest = AppVersion(release.version),
            let current = AppVersion(currentVersion),
            isTrusted(release.downloadURL),
            release.releaseNotesURL.map(isTrusted) ?? true
        else {
            return .invalidFeed
        }

        guard current < latest else { return .upToDate }

        if let minimum = release.minimumSystemVersion,
           let required = AppVersion(minimum) {
            let running = AppVersion("\(systemVersion.majorVersion).\(systemVersion.minorVersion).\(systemVersion.patchVersion)")
            if let running, running < required {
                return .requiresNewerSystem(release, minimum: minimum)
            }
        }
        return .available(release)
    }
}

import AppKit
import Foundation

/// Tells website (DMG) users when a newer ConvertIt is out.
///
/// Mac App Store copies are updated by the store, and App Review doesn't allow
/// pointing users at outside downloads, so the checker is fully disabled for
/// them: no network request is made and no update UI is shown.
@MainActor
@Observable
final class UpdateChecker {
    enum Status: Equatable {
        case idle
        case checking
        case upToDate
        case available(ReleaseInfo)
        case requiresNewerSystem(ReleaseInfo, minimum: String)
        case failed
    }

    static let feedURL = URL(string: "https://convertitapp.com/version.json")!

    /// Automatic checks happen at most this often.
    private static let checkInterval: TimeInterval = 24 * 60 * 60
    /// How often the running app wakes to see whether a check is due
    /// (menu bar apps often stay open for weeks).
    private static let pollInterval: TimeInterval = 6 * 60 * 60
    /// Let launch finish before touching the network.
    private static let launchDelay: TimeInterval = 15

    private enum Keys {
        static let automatic = "checkForUpdatesAutomatically"
        static let lastCheck = "updateLastCheckDate"
        #if DEBUG
        static let feedOverride = "updateFeedURLOverride"
        #endif
    }

    /// True when this copy came from the Mac App Store (it has a store receipt).
    let isAppStoreBuild: Bool
    let currentVersion: String

    private(set) var status: Status = .idle
    private(set) var lastCheck: Date?

    var checksAutomatically: Bool {
        didSet { UserDefaults.standard.set(checksAutomatically, forKey: Keys.automatic) }
    }

    /// Whether any update UI should appear at all.
    var isEnabled: Bool { !isAppStoreBuild }

    var availableRelease: ReleaseInfo? {
        if case .available(let release) = status { return release }
        return nil
    }

    private var pollTask: Task<Void, Never>?

    init(bundle: Bundle = .main) {
        isAppStoreBuild = Self.hasAppStoreReceipt(bundle: bundle)
        currentVersion = bundle.infoDictionary?["CFBundleShortVersionString"] as? String ?? "0"
        checksAutomatically = UserDefaults.standard.object(forKey: Keys.automatic) as? Bool ?? true
        lastCheck = UserDefaults.standard.object(forKey: Keys.lastCheck) as? Date
    }

    /// Call once at launch. Schedules background checks for DMG builds only.
    func start() {
        guard isEnabled, pollTask == nil else { return }
        pollTask = Task { [weak self] in
            try? await Task.sleep(for: .seconds(Self.launchDelay))
            while !Task.isCancelled {
                await self?.checkIfDue()
                try? await Task.sleep(for: .seconds(Self.pollInterval))
            }
        }
    }

    func checkIfDue() async {
        guard isEnabled, checksAutomatically else { return }
        if let lastCheck, Date().timeIntervalSince(lastCheck) < Self.checkInterval {
            return
        }
        await check()
    }

    /// Fetch the feed now (used by "Check Now" and the scheduled checks).
    func check() async {
        guard isEnabled, status != .checking else { return }
        status = .checking

        var request = URLRequest(url: feedURLToUse, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 20)
        request.setValue("ConvertIt/\(currentVersion)", forHTTPHeaderField: "User-Agent")

        do {
            let (data, response) = try await URLSession.shared.data(for: request)
            guard (response as? HTTPURLResponse)?.statusCode == 200 else {
                status = .failed
                return
            }
            lastCheck = Date()
            UserDefaults.standard.set(lastCheck, forKey: Keys.lastCheck)

            switch ReleaseInfo.evaluate(
                feed: data,
                currentVersion: currentVersion,
                systemVersion: ProcessInfo.processInfo.operatingSystemVersion
            ) {
            case .upToDate: status = .upToDate
            case .available(let release): status = .available(release)
            case .requiresNewerSystem(let release, let minimum): status = .requiresNewerSystem(release, minimum: minimum)
            case .invalidFeed: status = .failed
            }
        } catch {
            status = .failed
        }
    }

    func openDownload() {
        guard let release = availableRelease else { return }
        NSWorkspace.shared.open(release.downloadURL)
    }

    func openReleaseNotes() {
        let release: ReleaseInfo?
        switch status {
        case .available(let r), .requiresNewerSystem(let r, _): release = r
        default: release = nil
        }
        if let url = release?.releaseNotesURL {
            NSWorkspace.shared.open(url)
        }
    }

    private var feedURLToUse: URL {
        #if DEBUG
        // For testing only: defaults write sparkcustomer.com.Convert-It updateFeedURLOverride http://localhost:8765/version.json
        if let override = UserDefaults.standard.string(forKey: Keys.feedOverride),
           let url = URL(string: override) {
            return url
        }
        #endif
        return Self.feedURL
    }

    private static func hasAppStoreReceipt(bundle: Bundle) -> Bool {
        guard let url = bundle.appStoreReceiptURL else { return false }
        return FileManager.default.fileExists(atPath: url.path)
    }
}

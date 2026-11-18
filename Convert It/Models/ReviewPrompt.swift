import Foundation

/// Decides when to ask for an App Store rating. The system shows the dialog at most
/// three times a year and never in Developer ID (website) builds.
enum ReviewPrompt {
    static let conversionsBeforePrompt = 10
    static let minimumDaysSinceFirstUse: TimeInterval = 3 * 24 * 60 * 60

    private enum Keys {
        static let conversionCount = "reviewPromptConversionCount"
        static let firstUse = "reviewPromptFirstUse"
        static let lastPromptedVersion = "reviewPromptLastVersion"
    }

    /// Records a finished conversion; returns true when a rating request should be shown now.
    static func registerConversion(defaults: UserDefaults = .standard, now: Date = Date()) -> Bool {
        if defaults.object(forKey: Keys.firstUse) == nil {
            defaults.set(now, forKey: Keys.firstUse)
        }
        let count = defaults.integer(forKey: Keys.conversionCount) + 1
        defaults.set(count, forKey: Keys.conversionCount)

        let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? ""
        guard count >= conversionsBeforePrompt,
              defaults.string(forKey: Keys.lastPromptedVersion) != version,
              let firstUse = defaults.object(forKey: Keys.firstUse) as? Date,
              now.timeIntervalSince(firstUse) >= minimumDaysSinceFirstUse else {
            return false
        }

        defaults.set(version, forKey: Keys.lastPromptedVersion)
        return true
    }
}

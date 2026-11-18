import SwiftUI

/// "Updates" block in Settings. Only shown for website (DMG) builds.
struct UpdateSettingsSection: View {
    @Bindable var updates: UpdateChecker

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Toggle("Check for updates automatically", isOn: $updates.checksAutomatically)
                .toggleStyle(.checkbox)

            switch updates.status {
            case .available(let release):
                VStack(alignment: .leading, spacing: 6) {
                    Text("ConvertIt \(release.version) is available — you have \(updates.currentVersion).")
                        .font(.caption)
                        .fixedSize(horizontal: false, vertical: true)
                    HStack(spacing: 10) {
                        Button("Download") { updates.openDownload() }
                            .buttonStyle(.borderedProminent)
                            .controlSize(.small)
                        if release.releaseNotesURL != nil {
                            Button("What's new") { updates.openReleaseNotes() }
                                .buttonStyle(.borderless)
                                .font(.caption)
                        }
                    }
                }

            case .requiresNewerSystem(let release, let minimum):
                Text("ConvertIt \(release.version) is available but needs macOS \(minimum) or later.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)

            default:
                HStack(spacing: 8) {
                    Button("Check Now") {
                        Task { await updates.check() }
                    }
                    .buttonStyle(.borderless)
                    .font(.caption)
                    .disabled(updates.status == .checking)

                    if updates.status == .checking {
                        ProgressView()
                            .controlSize(.mini)
                    }
                }

                statusLine
            }
        }
    }

    @ViewBuilder
    private var statusLine: some View {
        switch updates.status {
        case .upToDate:
            Text("You're up to date (\(updates.currentVersion)).")
                .font(.caption2)
                .foregroundStyle(.secondary)
        case .failed:
            Text("Couldn't check for updates. Check your connection.")
                .font(.caption2)
                .foregroundStyle(.secondary)
        default:
            if let lastCheck = updates.lastCheck {
                Text("Last checked \(lastCheck.formatted(.relative(presentation: .named))).")
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
            }
        }
    }
}

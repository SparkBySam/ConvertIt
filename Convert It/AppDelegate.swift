import AppKit

extension Notification.Name {
    static let convertItOpenPopover = Notification.Name("convertItOpenPopover")
    static let convertItImportFiles = Notification.Name("convertItImportFiles")
    static let convertItQuickInput = Notification.Name("convertItQuickInput")
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
        // Required for NSServices — must use the void pasteboard provider signature
        // and a port name that matches CFBundleName (see Info.plist NSPortName).
        NSApp.servicesProvider = self
        NSUpdateDynamicServices()
        FFmpegProvisioner.prepareBundledCopyIfNeeded()
        FFmpegProvisioner.warmUp()
        StatusItemController.shared.install(settings: AppController.settings)
        AppController.updates.start()
    }

    /// Services → Convert with ConvertIt (selected text).
    /// Signature must be `messageName:userData:error:` returning void; results go on the pasteboard.
    @objc func convertText(
        _ pasteboard: NSPasteboard,
        userData: String?,
        error: AutoreleasingUnsafeMutablePointer<NSString?>?
    ) {
        let text = (
            pasteboard.string(forType: .string)
                ?? pasteboard.string(forType: NSPasteboard.PasteboardType("public.utf8-plain-text"))
                ?? pasteboard.string(forType: NSPasteboard.PasteboardType("public.plain-text"))
        )?
            .trimmingCharacters(in: .whitespacesAndNewlines)

        guard let text, !text.isEmpty else {
            error?.pointee = "ConvertIt needs selected text to convert." as NSString
            return
        }

        if let result = QuickConvert.evaluate(text) {
            pasteboard.clearContents()
            pasteboard.setString(result, forType: .string)
            return
        }

        DispatchQueue.main.async {
            AppController.settings.pendingQuickInput = text
            AppController.settings.selectedTab = .convert
            AppController.settings.unitMode = .quick
            StatusItemController.shared.showPopover()
        }
    }

    /// Services → Convert Media with ConvertIt (selected files).
    @objc func convertMediaFiles(
        _ pasteboard: NSPasteboard,
        userData: String?,
        error: AutoreleasingUnsafeMutablePointer<NSString?>?
    ) {
        guard let items = pasteboard.readObjects(forClasses: [NSURL.self], options: [
            .urlReadingFileURLsOnly: true,
        ]) as? [URL], !items.isEmpty else {
            error?.pointee = "ConvertIt needs one or more files to convert." as NSString
            return
        }

        DispatchQueue.main.async {
            AppController.settings.pendingImportURLs = items
            AppController.settings.selectedTab = .media
            AppController.settings.mediaTask = .convert
            StatusItemController.shared.showPopover()
        }
    }
}

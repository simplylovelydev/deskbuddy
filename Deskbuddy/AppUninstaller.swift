import Foundation
import AppKit

/// Handles clean uninstallation and full data resets so reinstalling Deskbuddy
/// starts completely fresh with the onboarding Setup Guide.
@MainActor
enum AppUninstaller {
    private static var bundleID: String {
        Bundle.main.bundleIdentifier ?? "com.mv33.Deskbuddy"
    }

    static var supportDirectoryURL: URL {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? URL(fileURLWithPath: NSHomeDirectory()).appendingPathComponent("Library/Application Support")
        return base.appendingPathComponent("Deskbuddy", isDirectory: true)
    }

    static var dataPathsToRemove: [String] {
        let home = NSHomeDirectory()
        let id = bundleID
        let candidates: [String] = [
            supportDirectoryURL.path,
            "\(home)/Library/Preferences/\(id).plist",
            "\(home)/Library/Caches/\(id)",
            "\(home)/Library/Caches/Deskbuddy",
            "\(home)/Library/Saved Application State/\(id).savedState",
            "\(home)/Library/HTTPStorages/\(id)",
            "\(home)/Library/HTTPStorages/\(id).binarycookies",
            "\(home)/Library/Logs/Deskbuddy"
        ]
        return Array(NSOrderedSet(array: candidates)).compactMap { $0 as? String }
    }

    static func canDeleteAppBundle() -> Bool {
        let appURL = Bundle.main.bundleURL
        guard appURL.pathExtension.lowercased() == "app" else { return false }
        let path = appURL.path
        if path.contains("/AppTranslocation/") || path.contains("/DerivedData/") {
            return false
        }
        let parentURL = appURL.deletingLastPathComponent()
        return FileManager.default.isWritableFile(atPath: parentURL.path)
    }

    /// Removes all Deskbuddy preferences, sprite packs, caches, and saved state,
    /// then relaunches so the Setup Guide starts fresh.
    static func resetAllDataAndRelaunch() {
        launchCleanupScript(removeAppBundle: false, relaunchApp: true)
    }

    /// Removes all Deskbuddy preferences, sprite packs, caches, saved state,
    /// and (when writable outside DerivedData) the app bundle itself.
    static func uninstallCompletely() -> Bool {
        let willRemoveBundle = canDeleteAppBundle()
        launchCleanupScript(removeAppBundle: willRemoveBundle, relaunchApp: false)
        return willRemoveBundle
    }

    private static func launchCleanupScript(removeAppBundle: Bool, relaunchApp: Bool) {
        let pid = ProcessInfo.processInfo.processIdentifier
        let id = bundleID
        let appPath = Bundle.main.bundleURL.path
        let fm = FileManager.default

        // Clear in-memory defaults immediately (script also clears cfprefsd after exit).
        UserDefaults.standard.removePersistentDomain(forName: id)
        UserDefaults.standard.synchronize()

        let tempDir = fm.temporaryDirectory.appendingPathComponent("DeskbuddyCleanup-\(UUID().uuidString)", isDirectory: true)
        let scriptURL = tempDir.appendingPathComponent("cleanup.sh")

        var removalLines: [String] = []
        for path in dataPathsToRemove {
            removalLines.append("rm -rf \(shellQuote(path))")
        }

        // Remove any temporary update/import folders left behind.
        let tmpRoot = fm.temporaryDirectory.path
        removalLines.append("rm -rf \(shellQuote(tmpRoot))/DeskbuddyUpdate-* \(shellQuote(tmpRoot))/DeskbuddyImport-*")

        let appRemovalLine: String
        if removeAppBundle {
            appRemovalLine = "rm -rf \(shellQuote(appPath))"
        } else {
            appRemovalLine = ":"
        }

        let relaunchLine: String
        if relaunchApp {
            relaunchLine = "/usr/bin/open -n \(shellQuote(appPath))"
        } else {
            relaunchLine = ":"
        }

        let script = """
        #!/bin/sh
        PID="$1"

        while kill -0 "$PID" 2>/dev/null; do
            sleep 0.15
        done

        # Clear defaults domain after exit so reinstalling starts with the Setup Guide.
        /usr/bin/defaults delete \(shellQuote(id)) >/dev/null 2>&1 || true
        sleep 0.15

        \(removalLines.joined(separator: "\n"))
        \(appRemovalLine)
        \(relaunchLine)
        rm -rf \(shellQuote(tempDir.path))
        """

        do {
            try fm.createDirectory(at: tempDir, withIntermediateDirectories: true)
            try script.write(to: scriptURL, atomically: true, encoding: .utf8)
            try fm.setAttributes([.posixPermissions: 0o755], ofItemAtPath: scriptURL.path)

            let process = Process()
            process.executableURL = URL(fileURLWithPath: "/bin/sh")
            process.arguments = [scriptURL.path, String(pid)]
            process.standardOutput = FileHandle.nullDevice
            process.standardError = FileHandle.nullDevice
            try process.run()
        } catch {
            // Fallback synchronous cleanup of data folders if shell script creation fails.
            for path in dataPathsToRemove {
                try? fm.removeItem(atPath: path)
            }
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
            NSApplication.shared.terminate(nil)
        }
    }

    private static func shellQuote(_ value: String) -> String {
        "'" + value.replacingOccurrences(of: "'", with: "'\"'\"'") + "'"
    }
}

import Foundation
import AppKit

/// Handles clean uninstallation and full data resets so reinstalling Deskbuddy
/// starts completely fresh with the onboarding Setup Guide and no leftover files
/// or macOS privacy permissions.
@MainActor
enum AppUninstaller {
    private static var bundleID: String {
        Bundle.main.bundleIdentifier ?? "com.mv33.Deskbuddy"
    }

    private static let tccServices: [String] = [
        "All",
        "ScreenCapture",
        "Calendar",
        "Reminders",
        "AddressBook",
        "AppleEvents",
        "SystemPolicyAllFiles",
        "SystemPolicyDesktopFolder",
        "SystemPolicyDocumentsFolder",
        "SystemPolicyDownloadsFolder",
        "Microphone"
    ]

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
            "\(home)/Library/WebKit/\(id)",
            "\(home)/Library/Logs/Deskbuddy"
        ]
        return Array(NSOrderedSet(array: candidates)).compactMap { $0 as? String }
    }

    static func canDeleteAppBundle() -> Bool {
        let appURL = Bundle.main.bundleURL.standardizedFileURL
        guard appURL.pathExtension.lowercased() == "app" else { return false }
        let path = appURL.path
        if path.contains("/AppTranslocation/") || path.contains("/DerivedData/") {
            return false
        }
        let parentURL = appURL.deletingLastPathComponent()
        return FileManager.default.isWritableFile(atPath: parentURL.path)
    }

    /// Removes all Deskbuddy preferences, sprite packs, caches, logs, and saved state,
    /// then relaunches so the Setup Guide starts fresh (keeps macOS permissions).
    static func resetAllDataAndRelaunch() {
        launchCleanupScript(
            removeAppBundle: false,
            resetPermissions: false,
            relaunchApp: true
        )
    }

    /// Resets macOS privacy permissions, removes all Deskbuddy files/folders/caches,
    /// unregisters from LaunchServices, and (when writable outside DerivedData)
    /// deletes the app bundle itself.
    static func uninstallCompletely() -> Bool {
        let willRemoveBundle = canDeleteAppBundle()
        launchCleanupScript(
            removeAppBundle: willRemoveBundle,
            resetPermissions: true,
            relaunchApp: false
        )
        return willRemoveBundle
    }

    private static func launchCleanupScript(
        removeAppBundle: Bool,
        resetPermissions: Bool,
        relaunchApp: Bool
    ) {
        let pid = ProcessInfo.processInfo.processIdentifier
        let id = bundleID
        let home = NSHomeDirectory()
        let appPath = Bundle.main.bundleURL.standardizedFileURL.path
        let fm = FileManager.default

        // Clear in-memory defaults immediately (script also deletes domain after exit).
        UserDefaults.standard.removePersistentDomain(forName: id)
        UserDefaults.standard.synchronize()

        let tempDir = fm.temporaryDirectory.appendingPathComponent("DeskbuddyCleanup-\(UUID().uuidString)", isDirectory: true)
        let scriptURL = tempDir.appendingPathComponent("cleanup.sh")
        let tmpRoot = fm.temporaryDirectory.path
        let quotedTmpRoot = shellQuote(tmpRoot)
        let quotedSelfTemp = shellQuote(tempDir.path)

        var removalLines: [String] = []
        for path in dataPathsToRemove {
            removalLines.append("/bin/rm -rf \(shellQuote(path))")
        }

        // Remove ByHost preference plists and any leftover temporary folders.
        let byHostGlob = "\(shellQuote("\(home)/Library/Preferences/ByHost/\(id)"))*.plist"
        removalLines.append("/bin/rm -rf \(byHostGlob)")
        removalLines.append("/bin/rm -rf \(quotedTmpRoot)/DeskbuddyUpdate-* \(quotedTmpRoot)/DeskbuddyImport-* \(quotedTmpRoot)/DeskbuddyDownload-* /tmp/deskbuddy*")
        removalLines.append("""
        for OLD_CLEANUP in \(quotedTmpRoot)/DeskbuddyCleanup-*; do
            if [ -e "$OLD_CLEANUP" ] && [ "$OLD_CLEANUP" != \(quotedSelfTemp) ]; then
                /bin/rm -rf "$OLD_CLEANUP"
            fi
        done
        """)

        let tccResetBlock: String
        if resetPermissions {
            let serviceList = tccServices.joined(separator: " ")
            tccResetBlock = """
            # Reset macOS TCC privacy permissions for this bundle ID after process exit.
            for SERVICE in \(serviceList); do
                /usr/bin/tccutil reset "$SERVICE" \(shellQuote(id)) >/dev/null 2>&1 || true
            done
            """
        } else {
            tccResetBlock = ":"
        }

        let appRemovalBlock: String
        if removeAppBundle {
            appRemovalBlock = """
            /System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister -u \(shellQuote(appPath)) >/dev/null 2>&1 || true
            /bin/rm -rf \(shellQuote(appPath))
            """
        } else {
            appRemovalBlock = ":"
        }

        let relaunchLine: String
        if relaunchApp {
            relaunchLine = "/usr/bin/open -n \(shellQuote(appPath)) >/dev/null 2>&1 || true"
        } else {
            relaunchLine = ":"
        }

        let script = """
        #!/bin/sh
        PID="$1"

        TRIES=0
        while kill -0 "$PID" 2>/dev/null; do
            sleep 0.15
            TRIES=$((TRIES + 1))
            if [ "$TRIES" -ge 80 ]; then
                break
            fi
        done

        # Clear defaults domain after exit so reinstalling starts with the Setup Guide.
        /usr/bin/defaults delete \(shellQuote(id)) >/dev/null 2>&1 || true
        sleep 0.15

        \(tccResetBlock)
        \(removalLines.joined(separator: "\n"))
        \(appRemovalBlock)
        \(relaunchLine)
        /bin/rm -rf \(quotedSelfTemp)
        """

        do {
            try fm.createDirectory(at: tempDir, withIntermediateDirectories: true)
            try script.write(to: scriptURL, atomically: true, encoding: .utf8)
            try fm.setAttributes([.posixPermissions: 0o755], ofItemAtPath: scriptURL.path)

            // Detach with nohup so terminating Deskbuddy never kills the cleanup script.
            let launcher = Process()
            launcher.executableURL = URL(fileURLWithPath: "/bin/sh")
            launcher.arguments = [
                "-c",
                "nohup /bin/sh \"$1\" \"$2\" </dev/null >/dev/null 2>&1 &",
                "deskbuddy-cleanup-launcher",
                scriptURL.path,
                String(pid)
            ]
            try launcher.run()
            launcher.waitUntilExit()
        } catch {
            // Fallback synchronous cleanup of data folders before optional TCC reset.
            for path in dataPathsToRemove {
                try? fm.removeItem(atPath: path)
            }
            if resetPermissions {
                for service in tccServices {
                    let process = Process()
                    process.executableURL = URL(fileURLWithPath: "/usr/bin/tccutil")
                    process.arguments = ["reset", service, id]
                    process.standardOutput = FileHandle.nullDevice
                    process.standardError = FileHandle.nullDevice
                    try? process.run()
                    process.waitUntilExit()
                }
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

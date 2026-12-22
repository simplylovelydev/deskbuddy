import SwiftUI
import AppKit
import Combine

struct GitHubReleaseAsset: Decodable, Equatable {
    let name: String
    let browserDownloadURL: URL
    let size: Int64
    let contentType: String?

    enum CodingKeys: String, CodingKey {
        case name
        case browserDownloadURL = "browser_download_url"
        case size
        case contentType = "content_type"
    }
}

struct GitHubRelease: Decodable, Equatable {
    let tagName: String
    let name: String?
    let body: String?
    let htmlURL: URL
    let publishedAt: String?
    let draft: Bool
    let prerelease: Bool
    let assets: [GitHubReleaseAsset]

    enum CodingKeys: String, CodingKey {
        case tagName = "tag_name"
        case name
        case body
        case htmlURL = "html_url"
        case publishedAt = "published_at"
        case draft
        case prerelease
        case assets
    }

    var displayVersion: String {
        let trimmed = tagName.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? (name ?? "Unknown") : trimmed
    }

    var preferredDMGAsset: GitHubReleaseAsset? {
        let dmgs = assets.filter { $0.name.lowercased().hasSuffix(".dmg") }
        guard !dmgs.isEmpty else { return nil }
        if let named = dmgs.first(where: { $0.name.localizedCaseInsensitiveContains("deskbuddy") }) {
            return named
        }
        if let universal = dmgs.first(where: { $0.name.localizedCaseInsensitiveContains("universal") }) {
            return universal
        }
        #if arch(arm64)
        if let arm = dmgs.first(where: {
            let lower = $0.name.lowercased()
            return lower.contains("arm64") || lower.contains("apple-silicon") || lower.contains("applesilicon")
        }) {
            return arm
        }
        #else
        if let intel = dmgs.first(where: {
            let lower = $0.name.lowercased()
            return lower.contains("x86_64") || lower.contains("x64") || lower.contains("intel")
        }) {
            return intel
        }
        #endif
        return dmgs.first
    }
}

enum UpdateState: Equatable {
    case idle
    case checking
    case upToDate(version: String)
    case updateAvailable(release: GitHubRelease, asset: GitHubReleaseAsset)
    case downloading(progress: Double, downloadedBytes: Int64, totalBytes: Int64, version: String)
    case installing(status: String)
    case error(message: String)
}

@MainActor
final class AppUpdateManager: ObservableObject {
    static let shared = AppUpdateManager()
    static let repository = "simplylovelydev/deskbuddy"
    private static let latestReleaseAPIURL = URL(string: "https://api.github.com/repos/\(repository)/releases/latest")
    private static let fallbackReleasesURL = URL(string: "https://github.com/\(repository)/releases/latest")

    @Published private(set) var state: UpdateState = .idle
    @Published private(set) var latestRelease: GitHubRelease?
    @Published private(set) var lastCheckedDate: Date?

    private var downloadTask: Task<Void, Never>?
    private var autoCheckScheduled = false
    private let dailyInterval: TimeInterval = 24 * 60 * 60

    private init() {
        let saved = BuddySettings.shared.lastUpdateCheckTimestamp
        if saved > 0 {
            lastCheckedDate = Date(timeIntervalSince1970: saved)
        }
    }

    // MARK: - Version Helpers

    var currentVersion: String {
        (Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String)?
            .trimmingCharacters(in: .whitespacesAndNewlines) ?? "1.0"
    }

    var currentBuild: String {
        (Bundle.main.infoDictionary?["CFBundleVersion"] as? String)?
            .trimmingCharacters(in: .whitespacesAndNewlines) ?? "1"
    }

    var currentVersionLabel: String {
        "v\(currentVersion) (\(currentBuild))"
    }

    var hasUpdateAvailable: Bool {
        if case .updateAvailable = state { return true }
        return false
    }

    var isBusy: Bool {
        switch state {
        case .checking, .downloading, .installing:
            return true
        default:
            return false
        }
    }

    /// Compares semantic version tags like "v1.2.3", "1.2", or "1.0.10-beta".
    nonisolated static func isVersion(_ candidate: String, newerThan current: String) -> Bool {
        let parsedCandidate = parseNumericVersion(candidate)
        let parsedCurrent = parseNumericVersion(current)
        let maxCount = max(parsedCandidate.count, parsedCurrent.count)

        for idx in 0..<maxCount {
            let lhs = idx < parsedCandidate.count ? parsedCandidate[idx] : 0
            let rhs = idx < parsedCurrent.count ? parsedCurrent[idx] : 0
            if lhs != rhs {
                return lhs > rhs
            }
        }
        return false
    }

    nonisolated private static func parseNumericVersion(_ raw: String) -> [Int] {
        var cleaned = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        if cleaned.lowercased().hasPrefix("v") {
            cleaned = String(cleaned.dropFirst())
        }
        // Drop pre-release/build metadata after '-' or '+'
        if let dash = cleaned.firstIndex(where: { $0 == "-" || $0 == "+" }) {
            cleaned = String(cleaned[..<dash])
        }
        let segments = cleaned.split(separator: ".").map { part -> Int in
            let digits = part.prefix { $0.isNumber }
            return Int(digits) ?? 0
        }
        return segments.isEmpty ? [0] : segments
    }

    // MARK: - Scheduling & Checking

    func scheduleAutomaticCheckIfNeeded() {
        guard !autoCheckScheduled else { return }
        autoCheckScheduled = true

        Task { [weak self] in
            // Wait until startup settles before touching the network.
            try? await Task.sleep(nanoseconds: 12_000_000_000)
            await self?.performDailyCheckIfDue()
        }
    }

    func performDailyCheckIfDue() async {
        let settings = BuddySettings.shared
        guard settings.autoCheckUpdates else { return }
        guard !ProcessInfo.processInfo.isLowPowerModeEnabled else { return }
        guard !isBusy else { return }

        let now = Date().timeIntervalSince1970
        let last = settings.lastUpdateCheckTimestamp
        if last > 0 && (now - last) < dailyInterval {
            return
        }
        await checkForUpdates(userInitiated: false)
    }

    func checkForUpdates(userInitiated: Bool) async {
        guard !isBusy else { return }

        state = .checking

        guard let apiURL = Self.latestReleaseAPIURL else {
            state = .error(message: "Invalid GitHub releases URL.")
            return
        }

        var request = URLRequest(url: apiURL, timeoutInterval: 15)
        request.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
        request.setValue("Deskbuddy/\(currentVersion)", forHTTPHeaderField: "User-Agent")

        do {
            let (data, response) = try await URLSession.shared.data(for: request)
            guard let http = response as? HTTPURLResponse else {
                state = .error(message: "Unexpected response from GitHub.")
                return
            }

            switch http.statusCode {
            case 200:
                break
            case 404:
                state = .error(message: "No published release found yet.")
                return
            case 403, 429:
                state = .error(message: "GitHub API rate limit reached. Try again later.")
                return
            default:
                state = .error(message: "GitHub returned HTTP \(http.statusCode).")
                return
            }

            let release = try JSONDecoder().decode(GitHubRelease.self, from: data)
            latestRelease = release

            let now = Date()
            lastCheckedDate = now
            BuddySettings.shared.lastUpdateCheckTimestamp = now.timeIntervalSince1970

            let isNewer = Self.isVersion(release.tagName, newerThan: currentVersion)
            if isNewer {
                if let dmg = release.preferredDMGAsset {
                    state = .updateAvailable(release: release, asset: dmg)
                    if !userInitiated {
                        NotificationCenter.default.post(
                            name: .triggerAlertBubble,
                            object: "Update \(release.displayVersion) is ready in Settings!"
                        )
                    }
                } else {
                    state = .error(message: "Release \(release.displayVersion) has no .dmg asset attached.")
                }
            } else {
                state = .upToDate(version: currentVersion)
                if userInitiated {
                    NotificationCenter.default.post(
                        name: .triggerBubble,
                        object: "You're up to date on v\(currentVersion)!"
                    )
                }
            }
        } catch is CancellationError {
            state = .idle
        } catch let urlError as URLError {
            if userInitiated {
                state = .error(message: urlError.localizedDescription)
            } else {
                state = .idle
            }
        } catch {
            if userInitiated {
                state = .error(message: "Failed to check updates: \(error.localizedDescription)")
            } else {
                state = .idle
            }
        }
    }

    // MARK: - Download & Install DMG

    func startInstall(release: GitHubRelease, asset: GitHubReleaseAsset) {
        guard !isBusy else { return }

        // Ensure current app bundle location is writable before downloading.
        let appURL = Bundle.main.bundleURL
        let parentURL = appURL.deletingLastPathComponent()
        let pathString = appURL.path

        if pathString.contains("/AppTranslocation/") || !FileManager.default.isWritableFile(atPath: parentURL.path) {
            state = .error(message: "Move Deskbuddy.app to /Applications to enable self-updating.")
            return
        }

        downloadTask?.cancel()
        state = .downloading(progress: 0, downloadedBytes: 0, totalBytes: max(asset.size, 0), version: release.displayVersion)

        downloadTask = Task { [weak self] in
            await self?.downloadAndInstall(release: release, asset: asset, targetAppURL: appURL)
        }
    }

    func cancelDownload() {
        downloadTask?.cancel()
        downloadTask = nil
        if let release = latestRelease,
           let dmg = release.preferredDMGAsset,
           Self.isVersion(release.tagName, newerThan: currentVersion) {
            state = .updateAvailable(release: release, asset: dmg)
        } else {
            state = .idle
        }
    }

    func openReleasePage() {
        if let release = latestRelease {
            NSWorkspace.shared.open(release.htmlURL)
            return
        }
        if let url = Self.fallbackReleasesURL {
            NSWorkspace.shared.open(url)
        }
    }

    private func downloadAndInstall(release: GitHubRelease, asset: GitHubReleaseAsset, targetAppURL: URL) async {
        let fm = FileManager.default
        let tempDir = fm.temporaryDirectory.appendingPathComponent("DeskbuddyUpdate-\(UUID().uuidString)", isDirectory: true)
        let dmgURL = tempDir.appendingPathComponent(asset.name)

        do {
            try fm.createDirectory(at: tempDir, withIntermediateDirectories: true)

            var request = URLRequest(url: asset.browserDownloadURL, timeoutInterval: 120)
            request.setValue("Deskbuddy/\(currentVersion)", forHTTPHeaderField: "User-Agent")

            let (bytes, response) = try await URLSession.shared.bytes(for: request)
            guard let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode) else {
                throw UpdateInstallError.message("Failed to download DMG (HTTP \((response as? HTTPURLResponse)?.statusCode ?? 0)).")
            }

            let expectedLength = http.expectedContentLength > 0 ? http.expectedContentLength : max(asset.size, 0)
            fm.createFile(atPath: dmgURL.path, contents: nil)
            let handle = try FileHandle(forWritingTo: dmgURL)
            defer {
                try? handle.close()
            }

            var buffer = Data()
            buffer.reserveCapacity(65_536)
            var totalRead: Int64 = 0
            var lastUIUpdate = Date.distantPast

            for try await byte in bytes {
                try Task.checkCancellation()
                buffer.append(byte)
                totalRead += 1

                if buffer.count >= 65_536 {
                    try handle.write(contentsOf: buffer)
                    buffer.removeAll(keepingCapacity: true)

                    let now = Date()
                    if now.timeIntervalSince(lastUIUpdate) >= 0.08 {
                        lastUIUpdate = now
                        let progress = expectedLength > 0 ? min(Double(totalRead) / Double(expectedLength), 1.0) : 0
                        state = .downloading(
                            progress: progress,
                            downloadedBytes: totalRead,
                            totalBytes: expectedLength,
                            version: release.displayVersion
                        )
                    }
                }
            }

            if !buffer.isEmpty {
                try handle.write(contentsOf: buffer)
            }

            try handle.close()

            state = .installing(status: "Mounting update image…")

            let expectedBundleID = Bundle.main.bundleIdentifier
            let stagedAppURL = try await Self.stageAppFromDMG(
                dmgURL: dmgURL,
                targetAppURL: targetAppURL,
                expectedBundleID: expectedBundleID
            )

            state = .installing(status: "Restarting Deskbuddy…")

            try Self.launchReplacementScriptAndTerminate(
                stagedAppURL: stagedAppURL,
                targetAppURL: targetAppURL,
                tempDirURL: tempDir
            )
        } catch is CancellationError {
            try? fm.removeItem(at: tempDir)
            downloadTask = nil
        } catch {
            try? fm.removeItem(at: tempDir)
            downloadTask = nil
            state = .error(message: error.localizedDescription)
        }
    }

    // MARK: - Background DMG Staging & Atomic Swap

    private enum UpdateInstallError: LocalizedError {
        case message(String)

        var errorDescription: String? {
            switch self {
            case .message(let text): return text
            }
        }
    }

    nonisolated private static func stageAppFromDMG(
        dmgURL: URL,
        targetAppURL: URL,
        expectedBundleID: String?
    ) async throws -> URL {
        try await Task.detached(priority: .userInitiated) {
            let attach = try runProcess(
                "/usr/bin/hdiutil",
                arguments: ["attach", dmgURL.path, "-nobrowse", "-readonly", "-noverify", "-plist"]
            )
            guard attach.exitCode == 0 else {
                let err = attach.stderr.trimmingCharacters(in: .whitespacesAndNewlines)
                throw UpdateInstallError.message(err.isEmpty ? "Could not mount the downloaded DMG." : "Could not mount DMG: \(err)")
            }

            guard let mountPoint = extractMountPoint(from: attach.stdoutData) else {
                throw UpdateInstallError.message("Could not locate mounted DMG volume.")
            }

            defer {
                let detach = try? runProcess("/usr/bin/hdiutil", arguments: ["detach", mountPoint, "-quiet"])
                if detach?.exitCode != 0 {
                    _ = try? runProcess("/usr/bin/hdiutil", arguments: ["detach", mountPoint, "-force", "-quiet"])
                }
            }

            let fm = FileManager.default
            let mountURL = URL(fileURLWithPath: mountPoint, isDirectory: true)
            let entries = try fm.contentsOfDirectory(
                at: mountURL,
                includingPropertiesForKeys: [.isDirectoryKey],
                options: [.skipsHiddenFiles]
            )
            let appBundles = entries.filter { $0.pathExtension.lowercased() == "app" }
            guard let sourceApp = appBundles.first(where: { $0.lastPathComponent.localizedCaseInsensitiveContains("deskbuddy") }) ?? appBundles.first else {
                throw UpdateInstallError.message("No .app bundle found inside the DMG.")
            }

            // Validate bundle identifier when available so we never overwrite with an unrelated app.
            let infoPlistURL = sourceApp.appendingPathComponent("Contents/Info.plist")
            guard let plistData = try? Data(contentsOf: infoPlistURL),
                  let plist = try? PropertyListSerialization.propertyList(from: plistData, format: nil) as? [String: Any] else {
                throw UpdateInstallError.message("Downloaded app is missing a valid Info.plist.")
            }

            if let expectedBundleID,
               let newBundleID = plist["CFBundleIdentifier"] as? String,
               newBundleID != expectedBundleID {
                throw UpdateInstallError.message("Bundle ID mismatch (\(newBundleID)). Update aborted.")
            }

            let parentDir = targetAppURL.deletingLastPathComponent()
            let stagedURL = parentDir.appendingPathComponent(".Deskbuddy-update-\(UUID().uuidString).app", isDirectory: true)
            if fm.fileExists(atPath: stagedURL.path) {
                try fm.removeItem(at: stagedURL)
            }

            let copyResult = try runProcess(
                "/usr/bin/ditto",
                arguments: [sourceApp.path, stagedURL.path]
            )
            guard copyResult.exitCode == 0 else {
                try? fm.removeItem(at: stagedURL)
                let err = copyResult.stderr.trimmingCharacters(in: .whitespacesAndNewlines)
                throw UpdateInstallError.message(err.isEmpty ? "Failed to copy updated app." : "Copy failed: \(err)")
            }

            // Clear quarantine flag so macOS doesn't block relaunch after self-update.
            _ = try? runProcess("/usr/bin/xattr", arguments: ["-dr", "com.apple.quarantine", stagedURL.path])

            return stagedURL
        }.value
    }

    private static func launchReplacementScriptAndTerminate(
        stagedAppURL: URL,
        targetAppURL: URL,
        tempDirURL: URL
    ) throws {
        let pid = ProcessInfo.processInfo.processIdentifier
        let backupURL = tempDirURL.appendingPathComponent("backup.app", isDirectory: true)
        let scriptURL = tempDirURL.appendingPathComponent("install_update.sh")

        let script = """
        #!/bin/sh
        PID="$1"
        TARGET="$2"
        STAGED="$3"
        BACKUP="$4"
        TEMPDIR="$5"

        while kill -0 "$PID" 2>/dev/null; do
            sleep 0.15
        done

        if [ -d "$TARGET" ]; then
            if ! mv "$TARGET" "$BACKUP"; then
                rm -rf "$STAGED" "$TEMPDIR"
                exit 1
            fi
        fi

        if ! mv "$STAGED" "$TARGET"; then
            if [ -d "$BACKUP" ]; then
                mv "$BACKUP" "$TARGET"
            fi
            rm -rf "$TEMPDIR"
            /usr/bin/open -n "$TARGET"
            exit 1
        fi

        rm -rf "$TEMPDIR"
        /usr/bin/open -n "$TARGET"
        """

        try script.write(to: scriptURL, atomically: true, encoding: .utf8)
        try FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: scriptURL.path)

        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/bin/sh")
        process.arguments = [
            scriptURL.path,
            String(pid),
            targetAppURL.path,
            stagedAppURL.path,
            backupURL.path,
            tempDirURL.path
        ]
        process.standardOutput = FileHandle.nullDevice
        process.standardError = FileHandle.nullDevice
        try process.run()

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
            NSApplication.shared.terminate(nil)
        }
    }

    private struct ProcessResult {
        let exitCode: Int32
        let stdoutData: Data
        let stderr: String
    }

    nonisolated private static func runProcess(_ executable: String, arguments: [String]) throws -> ProcessResult {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: executable)
        process.arguments = arguments

        let stdoutPipe = Pipe()
        let stderrPipe = Pipe()
        process.standardOutput = stdoutPipe
        process.standardError = stderrPipe

        try process.run()
        let stdoutData = stdoutPipe.fileHandleForReading.readDataToEndOfFile()
        let stderrData = stderrPipe.fileHandleForReading.readDataToEndOfFile()
        process.waitUntilExit()

        let stderr = String(data: stderrData, encoding: .utf8) ?? ""
        return ProcessResult(exitCode: process.terminationStatus, stdoutData: stdoutData, stderr: stderr)
    }

    nonisolated private static func extractMountPoint(from plistData: Data) -> String? {
        guard let plist = try? PropertyListSerialization.propertyList(from: plistData, format: nil) as? [String: Any],
              let entities = plist["system-entities"] as? [[String: Any]] else {
            return nil
        }
        for entity in entities {
            if let mount = entity["mount-point"] as? String, !mount.isEmpty {
                return mount
            }
        }
        return nil
    }
}

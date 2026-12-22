import SwiftUI
import AppKit
import Combine
import UniformTypeIdentifiers

/// Represents either the built-in Classic sprite pack (Assets.xcassets/Sprites/Classic)
/// or an imported user sprite pack stored in Application Support/Deskbuddy/Sprites/<FolderName>.
struct SpritePack: Identifiable, Equatable {
    static let builtInID = "Classic"

    /// Core 10 poses included in basic packs (and the built-in Classic pack).
    static let corePoses: [String] = [
        "idle", "blush", "kiss", "sit", "surprised", "music", "dance1", "dance2", "walk1", "walk2"
    ]

    /// Optional extra expressions supported by upcoming sprite packs.
    /// When missing from a pack, Deskbuddy smoothly adjusts using `fallbackPoses(for:)`.
    static let extraPoses: [String] = [
        "thinking", "writing", "call", "coding", "reading", "celebrate", "sleepy", "wave", "angry"
    ]

    static let allPoses: [String] = corePoses + extraPoses

    /// Ordered fallback chain for any pose (checked inside the active pack before falling back to Classic).
    static func fallbackPoses(for pose: String) -> [String] {
        switch pose {
        case "dance2":    return ["dance1", "idle"]
        case "walk2":     return ["walk1", "idle"]
        case "thinking":  return ["idle", "surprised"]
        case "writing":   return ["coding", "idle", "sit"]
        case "call":      return ["blush", "wave", "idle"]
        case "coding":    return ["writing", "thinking", "idle"]
        case "reading":   return ["thinking", "idle"]
        case "celebrate": return ["dance1", "kiss", "blush", "idle"]
        case "sleepy":    return ["sit", "idle"]
        case "wave":      return ["blush", "idle"]
        case "angry":     return ["surprised", "idle"]
        default:          return ["idle"]
        }
    }

    /// Short human-readable fallback description for Settings (e.g. "idle" when thinking isn't included).
    func bestAvailablePose(persona: BuddyPersona, requestedPose: String) -> (pose: String, isNative: Bool) {
        if isBuiltIn {
            let exactName = "Classic/\(persona.assetPrefix)_\(requestedPose)"
            if NSImage(named: exactName) != nil {
                return (requestedPose, true)
            }
            for candidate in Self.fallbackPoses(for: requestedPose) {
                if NSImage(named: "Classic/\(persona.assetPrefix)_\(candidate)") != nil {
                    return (candidate, false)
                }
            }
            return ("idle", false)
        }

        let primary = (persona == .bf) ? bfFiles : gfFiles
        let secondary = (persona == .bf) ? gfFiles : bfFiles

        if primary[requestedPose] != nil || sharedFiles[requestedPose] != nil {
            return (requestedPose, true)
        }
        if secondary[requestedPose] != nil && primary.isEmpty && sharedFiles.isEmpty {
            return (requestedPose, true)
        }

        for candidate in Self.fallbackPoses(for: requestedPose) {
            if primary[candidate] != nil || sharedFiles[candidate] != nil {
                return (candidate, false)
            }
            if secondary[candidate] != nil && primary.isEmpty && sharedFiles.isEmpty {
                return (candidate, false)
            }
        }
        return ("idle", false)
    }

    let id: String
    let name: String
    let isBuiltIn: Bool
    let folderURL: URL?

    /// File URLs matched by pose key ("idle", "thinking", "call", "walk1", etc.).
    let gfFiles: [String: URL]
    let bfFiles: [String: URL]
    let sharedFiles: [String: URL]

    var gfPoseCount: Int {
        if isBuiltIn { return Self.corePoses.count }
        return Self.corePoses.filter { gfFiles[$0] != nil || sharedFiles[$0] != nil }.count
    }

    var bfPoseCount: Int {
        if isBuiltIn { return Self.corePoses.count }
        return Self.corePoses.filter { bfFiles[$0] != nil || sharedFiles[$0] != nil }.count
    }

    var gfExtraCount: Int {
        if isBuiltIn { return 0 }
        return Self.extraPoses.filter { gfFiles[$0] != nil || sharedFiles[$0] != nil }.count
    }

    var bfExtraCount: Int {
        if isBuiltIn { return 0 }
        return Self.extraPoses.filter { bfFiles[$0] != nil || sharedFiles[$0] != nil }.count
    }

    var hasAnyPose: Bool {
        if isBuiltIn { return true }
        return !gfFiles.isEmpty || !bfFiles.isEmpty || !sharedFiles.isEmpty
    }

    var hasSeparatePersonas: Bool {
        !gfFiles.isEmpty && !bfFiles.isEmpty
    }

    var summaryLabel: String {
        if isBuiltIn { return "Built-in · 10/10 core" }
        if hasSeparatePersonas {
            let gfTag = gfExtraCount > 0 ? "\(gfPoseCount)+\(gfExtraCount)" : "\(gfPoseCount)"
            let bfTag = bfExtraCount > 0 ? "\(bfPoseCount)+\(bfExtraCount)" : "\(bfPoseCount)"
            return "GF \(gfTag) · BF \(bfTag)"
        }
        let bestCore = max(gfPoseCount, bfPoseCount)
        let bestExtra = max(gfExtraCount, bfExtraCount)
        if bestExtra > 0 {
            return "\(bestCore)/10 core · +\(bestExtra) extra"
        }
        return "\(bestCore)/10 core"
    }

    func poseURL(persona: BuddyPersona, pose: String) -> (url: URL?, resolvedPose: String, isNative: Bool) {
        let primary = (persona == .bf) ? bfFiles : gfFiles
        let secondary = (persona == .bf) ? gfFiles : bfFiles

        func find(_ key: String) -> URL? {
            if let exact = primary[key] { return exact }
            if let shared = sharedFiles[key] { return shared }
            if let other = secondary[key], primary.isEmpty && sharedFiles.isEmpty { return other }
            return nil
        }

        if let exact = find(pose) {
            return (exact, pose, true)
        }

        for candidate in Self.fallbackPoses(for: pose) {
            if let alt = find(candidate) {
                return (alt, candidate, false)
            }
        }

        if let any = primary.values.first ?? sharedFiles.values.first ?? secondary.values.first {
            return (any, "idle", false)
        }
        return (nil, "idle", false)
    }

    func matchedPoseSet(for persona: BuddyPersona) -> Set<String> {
        if isBuiltIn {
            var matched: Set<String> = []
            for pose in Self.allPoses {
                if NSImage(named: "Classic/\(persona.assetPrefix)_\(pose)") != nil {
                    matched.insert(pose)
                }
            }
            return matched
        }
        var matched: Set<String> = []
        let primary = (persona == .bf) ? bfFiles : gfFiles
        for pose in Self.allPoses where primary[pose] != nil || sharedFiles[pose] != nil {
            matched.insert(pose)
        }
        return matched
    }

    static var builtInClassic: SpritePack {
        SpritePack(
            id: builtInID,
            name: "Classic",
            isBuiltIn: true,
            folderURL: nil,
            gfFiles: [:],
            bfFiles: [:],
            sharedFiles: [:]
        )
    }
}

/// Manages importing, scanning, caching, selecting, and removing user sprite packs
/// extracted from zip files or chosen directly as folders.
@MainActor
final class SpritePackManager: ObservableObject {
    static let shared = SpritePackManager()

    private static let activePackKey = "activeSpritePackID"
    nonisolated private static let supportedExtensions: Set<String> = ["png", "jpg", "jpeg", "webp", "gif"]

    @Published private(set) var packs: [SpritePack] = [.builtInClassic]
    @Published var activePackID: String {
        didSet {
            UserDefaults.standard.set(activePackID, forKey: Self.activePackKey)
            NotificationCenter.default.post(name: .spritePackChanged, object: activePackID)
        }
    }
    @Published var lastImportMessage: String?
    @Published var lastImportIsError: Bool = false

    private var imageCache: [String: NSImage] = [:]
    private let fileManager = FileManager.default

    var activePack: SpritePack {
        packs.first(where: { $0.id == activePackID }) ?? .builtInClassic
    }

    var spritesRootURL: URL {
        let appSupport = fileManager.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? URL(fileURLWithPath: NSHomeDirectory()).appendingPathComponent("Library/Application Support")
        return appSupport
            .appendingPathComponent("Deskbuddy", isDirectory: true)
            .appendingPathComponent("Sprites", isDirectory: true)
    }

    private init() {
        let saved = UserDefaults.standard.string(forKey: Self.activePackKey) ?? SpritePack.builtInID
        self.activePackID = saved
        ensureSpritesDirectoryExists()
        reloadPacks()
    }

    private func ensureSpritesDirectoryExists() {
        try? fileManager.createDirectory(at: spritesRootURL, withIntermediateDirectories: true)
    }

    func openSpritesFolderInFinder() {
        ensureSpritesDirectoryExists()
        NSWorkspace.shared.open(spritesRootURL)
    }

    func selectPack(_ pack: SpritePack) {
        activePackID = pack.id
        lastImportMessage = "Switched sprite pack to \(pack.name)."
        lastImportIsError = false
    }

    func reloadPacks() {
        ensureSpritesDirectoryExists()
        imageCache.removeAll()
        SpriteMetrics.clearCache()

        var discovered: [SpritePack] = [.builtInClassic]

        if let contents = try? fileManager.contentsOfDirectory(
            at: spritesRootURL,
            includingPropertiesForKeys: [.isDirectoryKey],
            options: [.skipsHiddenFiles]
        ) {
            let folders = contents.filter { url in
                (try? url.resourceValues(forKeys: [.isDirectoryKey]).isDirectory) == true
            }
            .sorted { $0.lastPathComponent.localizedCaseInsensitiveCompare($1.lastPathComponent) == .orderedAscending }

            for folder in folders {
                let pack = Self.scanFolder(folder)
                if pack.hasAnyPose {
                    discovered.append(pack)
                }
            }
        }

        packs = discovered
        if !discovered.contains(where: { $0.id == activePackID }) {
            activePackID = SpritePack.builtInID
        }
    }

    /// Resolves an NSImage for the given pack/persona/pose (from Assets.xcassets for Classic or disk cache for custom packs).
    /// Automatically walks the pose fallback chain if an extra expression isn't present in the pack yet.
    func image(packID: String? = nil, persona: BuddyPersona, pose: String) -> (image: NSImage?, cacheKey: String) {
        let pack = packID.flatMap { id in packs.first(where: { $0.id == id }) } ?? activePack

        if pack.isBuiltIn {
            let candidates = [pose] + SpritePack.fallbackPoses(for: pose)
            for candidate in candidates {
                let assetName = "Classic/\(persona.assetPrefix)_\(candidate)"
                if let img = NSImage(named: assetName) {
                    return (img, assetName)
                }
            }
            for candidate in candidates {
                let fallback = "Classic/gf_\(candidate)"
                if let img = NSImage(named: fallback) {
                    return (img, fallback)
                }
            }
            return (NSImage(named: "Classic/gf_idle"), "Classic/gf_idle")
        }

        let resolved = pack.poseURL(persona: persona, pose: pose)
        if let url = resolved.url {
            let key = "disk:\(url.path)"
            if let cached = imageCache[key] {
                return (cached, key)
            }
            if let loaded = NSImage(contentsOf: url) {
                imageCache[key] = loaded
                return (loaded, key)
            }
        }

        // Fall back to Classic only if the custom pack has zero readable images.
        let candidates = [pose] + SpritePack.fallbackPoses(for: pose)
        for candidate in candidates {
            let classicName = "Classic/\(persona.assetPrefix)_\(candidate)"
            if let img = NSImage(named: classicName) {
                return (img, classicName)
            }
        }
        return (NSImage(named: "Classic/gf_idle"), "Classic/gf_idle")
    }

    func removePack(_ pack: SpritePack) {
        guard !pack.isBuiltIn, let folderURL = pack.folderURL else { return }
        do {
            try fileManager.removeItem(at: folderURL)
            if activePackID == pack.id {
                activePackID = SpritePack.builtInID
            }
            reloadPacks()
            lastImportMessage = "Removed \"\(pack.name)\"."
            lastImportIsError = false
        } catch {
            lastImportMessage = "Could not remove \"\(pack.name)\": \(error.localizedDescription)"
            lastImportIsError = true
        }
    }

    // MARK: - Importing Folders & ZIPs

    func pickAndImportFolder() {
        let panel = NSOpenPanel()
        panel.title = "Select Extracted Sprite Folder"
        panel.message = "The folder name will be used as the sprite pack name."
        panel.prompt = "Import Pack"
        panel.canChooseFiles = false
        panel.canChooseDirectories = true
        panel.allowsMultipleSelection = false
        panel.canCreateDirectories = false

        guard panel.runModal() == .OK, let selectedURL = panel.url else { return }
        importFolder(from: selectedURL)
    }

    func pickAndImportZip() {
        let panel = NSOpenPanel()
        panel.title = "Select Sprite Pack ZIP"
        panel.message = "Deskbuddy will extract it and use the folder name as the sprite name."
        panel.prompt = "Import ZIP"
        panel.canChooseFiles = true
        panel.canChooseDirectories = false
        panel.allowsMultipleSelection = false
        panel.allowedContentTypes = [.zip]

        guard panel.runModal() == .OK, let zipURL = panel.url else { return }
        importZip(from: zipURL)
    }

    func importFolder(from sourceURL: URL) {
        ensureSpritesDirectoryExists()

        // If the selected folder only wraps a single subfolder (common after extracting a zip), unwrap it.
        let effectiveURL = Self.unwrapSingleWrapperFolder(sourceURL)
        let previewScan = Self.scanFolder(effectiveURL)
        guard previewScan.hasAnyPose else {
            lastImportMessage = "No matching sprite images found in \"\(sourceURL.lastPathComponent)\". Name files like idle.png, blush.png, walk1.png, etc."
            lastImportIsError = true
            return
        }

        let packName = sanitizePackName(effectiveURL.lastPathComponent)
        guard packName != SpritePack.builtInID else {
            lastImportMessage = "Please rename the folder — \"Classic\" is reserved for the built-in pack."
            lastImportIsError = true
            return
        }

        let destinationURL = spritesRootURL.appendingPathComponent(packName, isDirectory: true)
        do {
            if fileManager.fileExists(atPath: destinationURL.path) {
                try fileManager.removeItem(at: destinationURL)
            }
            try fileManager.copyItem(at: effectiveURL, to: destinationURL)
            reloadPacks()
            activePackID = packName
            let imported = packs.first(where: { $0.id == packName })
            let summary = imported?.summaryLabel ?? "imported"
            lastImportMessage = "Imported \"\(packName)\" (\(summary))!"
            lastImportIsError = false
        } catch {
            lastImportMessage = "Import failed: \(error.localizedDescription)"
            lastImportIsError = true
        }
    }

    func importZip(from zipURL: URL) {
        let zipStem = zipURL.deletingPathExtension().lastPathComponent
        lastImportMessage = "Extracting \"\(zipURL.lastPathComponent)\"..."
        lastImportIsError = false

        Task.detached(priority: .userInitiated) {
            let fm = FileManager.default
            let tempDir = fm.temporaryDirectory.appendingPathComponent("DeskbuddyImport-\(UUID().uuidString)", isDirectory: true)
            defer {
                try? fm.removeItem(at: tempDir)
            }

            do {
                try fm.createDirectory(at: tempDir, withIntermediateDirectories: true)
                let process = Process()
                process.executableURL = URL(fileURLWithPath: "/usr/bin/unzip")
                process.arguments = ["-oq", zipURL.path, "-d", tempDir.path]
                try process.run()
                process.waitUntilExit()

                guard process.terminationStatus == 0 else {
                    await MainActor.run {
                        let manager = SpritePackManager.shared
                        manager.lastImportMessage = "Failed to extract \"\(zipURL.lastPathComponent)\"."
                        manager.lastImportIsError = true
                    }
                    return
                }

                // Remove macOS __MACOSX metadata folder if present
                let macosxDir = tempDir.appendingPathComponent("__MACOSX")
                if fm.fileExists(atPath: macosxDir.path) {
                    try? fm.removeItem(at: macosxDir)
                }

                let rootFolder = Self.unwrapSingleWrapperFolder(tempDir)
                let fallbackName = (rootFolder.path == tempDir.path) ? zipStem : rootFolder.lastPathComponent

                await MainActor.run {
                    let manager = SpritePackManager.shared
                    manager.finishImportingExtractedFolder(rootFolder, preferredName: fallbackName)
                }
            } catch {
                let message = error.localizedDescription
                await MainActor.run {
                    let manager = SpritePackManager.shared
                    manager.lastImportMessage = "ZIP extraction error: \(message)"
                    manager.lastImportIsError = true
                }
            }
        }
    }

    private func finishImportingExtractedFolder(_ sourceURL: URL, preferredName: String) {
        ensureSpritesDirectoryExists()
        let previewScan = Self.scanFolder(sourceURL)
        guard previewScan.hasAnyPose else {
            lastImportMessage = "No matching sprite images found inside \"\(preferredName)\"."
            lastImportIsError = true
            return
        }

        let packName = sanitizePackName(preferredName)
        guard packName != SpritePack.builtInID else {
            lastImportMessage = "Please rename the folder/zip — \"Classic\" is reserved for the built-in pack."
            lastImportIsError = true
            return
        }

        let destinationURL = spritesRootURL.appendingPathComponent(packName, isDirectory: true)
        do {
            if fileManager.fileExists(atPath: destinationURL.path) {
                try fileManager.removeItem(at: destinationURL)
            }
            try fileManager.copyItem(at: sourceURL, to: destinationURL)
            reloadPacks()
            activePackID = packName
            let imported = packs.first(where: { $0.id == packName })
            let summary = imported?.summaryLabel ?? "imported"
            lastImportMessage = "Imported \"\(packName)\" (\(summary))!"
            lastImportIsError = false
        } catch {
            lastImportMessage = "Import failed: \(error.localizedDescription)"
            lastImportIsError = true
        }
    }

    private func sanitizePackName(_ raw: String) -> String {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        let invalid = CharacterSet(charactersIn: "/:\\")
        let cleaned = trimmed.components(separatedBy: invalid).joined(separator: " ").trimmingCharacters(in: .whitespacesAndNewlines)
        return cleaned.isEmpty ? "CustomPack" : cleaned
    }

    // MARK: - Smart Folder Scanner

    nonisolated private static func unwrapSingleWrapperFolder(_ url: URL) -> URL {
        let fm = FileManager.default
        var current = url
        for _ in 0..<3 {
            guard let items = try? fm.contentsOfDirectory(
                at: current,
                includingPropertiesForKeys: [.isDirectoryKey],
                options: [.skipsHiddenFiles]
            ) else { break }

            let validItems = items.filter { $0.lastPathComponent != "__MACOSX" }
            if validItems.count == 1,
               let only = validItems.first,
               (try? only.resourceValues(forKeys: [.isDirectoryKey]).isDirectory) == true {
                let lower = only.lastPathComponent.lowercased()
                // Don't unwrap if the single subfolder is already a persona folder like GF/ or BF/
                if lower == "gf" || lower == "bf" || lower == "girl" || lower == "boy" {
                    break
                }
                current = only
            } else {
                break
            }
        }
        return current
    }

    nonisolated private static func scanFolder(_ folderURL: URL) -> SpritePack {
        let fm = FileManager.default
        var gfFiles: [String: URL] = [:]
        var bfFiles: [String: URL] = [:]
        var sharedFiles: [String: URL] = [:]

        guard let enumerator = fm.enumerator(
            at: folderURL,
            includingPropertiesForKeys: [.isRegularFileKey],
            options: [.skipsHiddenFiles]
        ) else {
            return SpritePack(
                id: folderURL.lastPathComponent,
                name: folderURL.lastPathComponent,
                isBuiltIn: false,
                folderURL: folderURL,
                gfFiles: [:],
                bfFiles: [:],
                sharedFiles: [:]
            )
        }

        var imageURLs: [URL] = []
        for case let fileURL as URL in enumerator {
            if fileURL.pathComponents.contains("__MACOSX") { continue }
            let ext = fileURL.pathExtension.lowercased()
            guard supportedExtensions.contains(ext) else { continue }
            imageURLs.append(fileURL)
        }

        imageURLs.sort { $0.lastPathComponent.localizedCaseInsensitiveCompare($1.lastPathComponent) == .orderedAscending }

        let baseComponents = folderURL.standardizedFileURL.pathComponents.count

        for fileURL in imageURLs {
            let relativeComponents = Array(fileURL.standardizedFileURL.pathComponents.dropFirst(baseComponents))
            let parentFolders = relativeComponents.dropLast().map { $0.lowercased() }
            let stem = fileURL.deletingPathExtension().lastPathComponent

            var personaScope: String = "shared"
            if parentFolders.contains(where: { $0 == "gf" || $0 == "girl" || $0 == "female" }) {
                personaScope = "gf"
            } else if parentFolders.contains(where: { $0 == "bf" || $0 == "boy" || $0 == "male" }) {
                personaScope = "bf"
            }

            let parsed = parsePersonaAndPose(from: stem)
            if personaScope == "shared", let detectedPersona = parsed.persona {
                personaScope = detectedPersona
            }

            guard let pose = parsed.pose else { continue }

            switch personaScope {
            case "gf":
                if gfFiles[pose] == nil { gfFiles[pose] = fileURL }
            case "bf":
                if bfFiles[pose] == nil { bfFiles[pose] = fileURL }
            default:
                if sharedFiles[pose] == nil { sharedFiles[pose] = fileURL }
            }
        }

        let name = folderURL.lastPathComponent
        return SpritePack(
            id: name,
            name: name,
            isBuiltIn: false,
            folderURL: folderURL,
            gfFiles: gfFiles,
            bfFiles: bfFiles,
            sharedFiles: sharedFiles
        )
    }

    nonisolated private static func parsePersonaAndPose(from rawStem: String) -> (persona: String?, pose: String?) {
        let lower = rawStem.lowercased().trimmingCharacters(in: .whitespacesAndNewlines)
        var detectedPersona: String?
        var cleaned = lower

        let gfPrefixes = ["gf_", "gf-", "gf ", "girl_", "girl-"]
        let bfPrefixes = ["bf_", "bf-", "bf ", "boy_", "boy-"]
        let neutralPrefixes = ["buddy_", "buddy-", "sprite_", "sprite-", "avatar_", "avatar-"]

        if let prefix = gfPrefixes.first(where: { cleaned.hasPrefix($0) }) {
            detectedPersona = "gf"
            cleaned = String(cleaned.dropFirst(prefix.count))
        } else if let prefix = bfPrefixes.first(where: { cleaned.hasPrefix($0) }) {
            detectedPersona = "bf"
            cleaned = String(cleaned.dropFirst(prefix.count))
        } else if let prefix = neutralPrefixes.first(where: { cleaned.hasPrefix($0) }) {
            cleaned = String(cleaned.dropFirst(prefix.count))
        }

        let compact = cleaned
            .replacingOccurrences(of: "_", with: "")
            .replacingOccurrences(of: "-", with: "")
            .replacingOccurrences(of: " ", with: "")

        let pose: String?
        if compact.contains("dance2") || compact.contains("danceb") {
            pose = "dance2"
        } else if compact.contains("dance1") || compact.contains("dancea") || compact.contains("dance") {
            pose = "dance1"
        } else if compact.contains("walk2") || compact.contains("walkb") || compact.contains("run2") {
            pose = "walk2"
        } else if compact.contains("walk1") || compact.contains("walka") || compact.contains("walk") || compact.contains("run1") {
            pose = "walk1"
        } else if compact.contains("music") || compact.contains("headphone") || compact.contains("listen") || compact.contains("vibe") || compact.contains("song") {
            // Checked before "call"/"phone" because "headphones" contains "phone".
            pose = "music"
        } else if compact.contains("thinking") || compact.contains("think") || compact.contains("ponder") || compact.contains("wonder") || compact.contains("hmm") || compact.contains("brainstorm") {
            pose = "thinking"
        } else if compact.contains("writing") || compact.contains("write") || compact.contains("typing") || compact.contains("type") || compact.contains("note") || compact.contains("journal") || compact.contains("draw") {
            pose = "writing"
        } else if compact.contains("coding") || compact.contains("code") || compact.contains("laptop") || compact.contains("computer") || compact.contains("program") || compact.contains("dev") || compact.contains("study") || compact.contains("work") {
            pose = "coding"
        } else if compact.contains("reading") || compact.contains("read") || compact.contains("book") || compact.contains("mail") || compact.contains("email") || compact.contains("letter") || compact.contains("message") || compact.contains("msg") {
            pose = "reading"
        } else if compact.contains("call") || compact.contains("phone") || compact.contains("talk") {
            pose = "call"
        } else if compact.contains("celebrat") || compact.contains("cheer") || compact.contains("party") || compact.contains("victory") || compact.contains("excited") || compact.contains("birthday") || compact.contains("bday") || compact.contains("yay") {
            pose = "celebrate"
        } else if compact.contains("sleepy") || compact.contains("tired") || compact.contains("yawn") || compact.contains("drowsy") || compact.contains("snooze") || compact.contains("nap") {
            // Checked before "sit" because "sleepy" contains "sleep".
            pose = "sleepy"
        } else if compact.contains("wave") || compact.contains("waving") || compact.contains("hello") || compact.contains("greet") || compact.contains("hey") || compact.contains("bye") {
            pose = "wave"
        } else if compact.contains("angry") || compact.contains("mad") || compact.contains("pout") || compact.contains("annoy") || compact.contains("grumpy") || compact.contains("upset") || compact.contains("frustrat") {
            pose = "angry"
        } else if compact.contains("surprised") || compact.contains("surprise") || compact.contains("shock") || compact.contains("wow") || compact.contains("alert") {
            pose = "surprised"
        } else if compact.contains("kiss") || compact.contains("love") || compact.contains("heart") {
            pose = "kiss"
        } else if compact.contains("blush") || compact.contains("shy") || compact.contains("happy") || compact.contains("smile") || compact.contains("cute") {
            pose = "blush"
        } else if compact.contains("sit") || compact.contains("sleep") || compact.contains("rest") || compact.contains("zzz") {
            pose = "sit"
        } else if compact.contains("idle") || compact.contains("normal") || compact.contains("default") || compact.contains("stand") {
            pose = "idle"
        } else {
            pose = nil
        }

        return (detectedPersona, pose)
    }
}

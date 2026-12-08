import Foundation
import CryptoKit
import Darwin

let fm = FileManager.default
let home = fm.homeDirectoryForCurrentUser
let steamApps = home.appendingPathComponent("Library/Application Support/Steam/steamapps")
let defaultTarget = home.appendingPathComponent("Applications/Defilade-Mods.app")
let runtimeFiles = ["boot.gd", "boot.tscn", "prepare.gd"]
let starterVersion = "1.0.0"

func tr(_ english: String, _ german: String) -> String {
    Locale.preferredLanguages.first?.hasPrefix("de") == true ? german : english
}

struct SetupError: LocalizedError {
    let message: String
    init(_ message: String) { self.message = message }
    var errorDescription: String? { message }
}

func file(_ directory: URL, _ relative: String) -> URL {
    directory.appendingPathComponent(relative)
}

func digest(_ data: Data) -> String {
    SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined()
}

func findSteamGame() -> URL? {
    var libraries = [steamApps]
    let vdf = file(steamApps, "libraryfolders.vdf")
    if let text = try? String(contentsOf: vdf, encoding: .utf8),
       let pattern = try? NSRegularExpression(pattern: #""path"\s+"([^"]+)""#) {
        for match in pattern.matches(in: text, range: NSRange(text.startIndex..., in: text)) {
            if let range = Range(match.range(at: 1), in: text) {
                libraries.append(URL(fileURLWithPath: String(text[range])).appendingPathComponent("steamapps"))
            }
        }
    }
    return libraries.map { file($0, "common/Defilade Demo/Defilade.app") }
        .first { fm.fileExists(atPath: file($0, "Contents/Resources/Defilade.pck").path) }
}

enum Mod: CaseIterable {
    case extender, tickets
    var folder: String { self == .extender ? "DefiladeSE" : "no_ticket_loss" }
    var files: [String] {
        self == .extender ? ["core/DefiladeSE.gd", "core/DefiladeAPI.gd", "ui/ModMenu.gd"] : ["mod.json", "main.gd"]
    }
    var title: String { self == .extender ? "DefiladeSE" : "No Ticket Loss" }

    func read(from selection: URL) throws -> [String: Data] {
        // Accept a Nexus wrapper folder, its mods folder, or the mod directory itself.
        var candidates = [selection]
        let keys: [URLResourceKey] = [.isDirectoryKey, .isSymbolicLinkKey]
        if let children = fm.enumerator(at: selection, includingPropertiesForKeys: keys,
                                        options: [.skipsHiddenFiles, .skipsPackageDescendants]) {
            var visited = 0
            for case let url as URL in children {
                visited += 1
                guard visited <= 4000 else {
                    throw SetupError(tr("Select the extracted \(title) folder itself.", "Wähle direkt den entpackten Ordner von \(title)."))
                }
                let values = try url.resourceValues(forKeys: Set(keys))
                if values.isSymbolicLink == true { children.skipDescendants(); continue }
                if values.isDirectory == true { candidates.append(url) }
                if children.level >= 4 { children.skipDescendants() }
            }
        }
        let root = selection.resolvingSymlinksInPath().standardizedFileURL.path + "/"
        var matches: [[String: Data]] = []
        for dir in candidates {
            let paths = files.map { file(dir, $0) }
            guard paths.allSatisfy({ fm.fileExists(atPath: $0.path) }) else { continue }
            var result: [String: Data] = [:]
            for (relative, url) in zip(files, paths) {
                let v = try url.resourceValues(forKeys: [.isRegularFileKey, .fileSizeKey])
                guard url.resolvingSymlinksInPath().standardizedFileURL.path.hasPrefix(root),
                      v.isRegularFile == true, let size = v.fileSize, (1...4_194_304).contains(size) else {
                    throw SetupError(tr("Unexpected file in \(title): \(relative)", "Unerwartete Datei in \(title): \(relative)"))
                }
                result[folder + "/" + relative] = try Data(contentsOf: url)
            }
            if self == .tickets {
                guard let data = result[folder + "/mod.json"],
                      let manifest = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any],
                      manifest["id"] as? String == folder, manifest["entry"] as? String == "main.gd" else { continue }
            }
            matches.append(result)
        }
        guard matches.count == 1, let match = matches.first else {
            throw SetupError(tr("Could not identify one copy of \(title). Unzip the Nexus download and choose its own folder.",
                                "Keine eindeutige Kopie von \(title) gefunden. Entpacke den Nexus-Download und wähle seinen Ordner."))
        }
        return match
    }
}

@discardableResult
func run(_ program: String, _ arguments: [String], in directory: URL? = nil, timeout: Double = 180) throws -> String {
    let task = Process()
    task.executableURL = URL(fileURLWithPath: program)
    task.arguments = arguments
    task.currentDirectoryURL = directory
    let pipe = Pipe()
    task.standardOutput = pipe
    task.standardError = pipe
    try task.run()
    let stop = DispatchWorkItem { if task.isRunning { task.terminate() } }
    DispatchQueue.global().asyncAfter(deadline: .now() + timeout, execute: stop)
    defer { stop.cancel() }
    let output = pipe.fileHandleForReading.readDataToEndOfFile()
    task.waitUntilExit()
    let message = String(decoding: output, as: UTF8.self)
    guard task.terminationStatus == 0 else {
        throw SetupError("\(task.executableURL!.lastPathComponent) (\(task.terminationStatus))\n\(message.suffix(900))")
    }
    return message
}

func makeDirectory(_ path: URL) throws {
    try fm.createDirectory(at: path, withIntermediateDirectories: true)
}

func prepare(_ resources: URL, engine: URL, assets: URL, work: URL) throws {
    let start = file(resources, "mod_start")
    try makeDirectory(start)
    for name in runtimeFiles { try fm.copyItem(at: file(assets, name), to: file(start, name)) }
    let project = file(resources, "project.godot")
    let scene = file(start, "prepare.tscn")
    try """
    config_version=5
    [application]
    config/name="Defilade Mod Starter Setup"
    run/main_scene="res://mod_start/prepare.tscn"
    """.write(to: project, atomically: true, encoding: .utf8)
    try """
    [gd_scene load_steps=2 format=3]
    [ext_resource type="Script" path="res://mod_start/prepare.gd" id="1"]
    [node name="Setup" type="Node"]
    script = ExtResource("1")
    """.write(to: scene, atomically: true, encoding: .utf8)
    let log = try run(engine.path, ["--headless", "--accessibility", "disabled", "--render-thread", "safe",
                                    "--log-file", file(work, "prepare.log").path, "--quit-after", "20"], in: work, timeout: 90)
    guard log.contains("[Defilade Mac] PREPARED") else {
        throw SetupError(tr("The game build could not be prepared.", "Diese Spielversion konnte nicht vorbereitet werden.") + "\n" + log.suffix(750))
    }
    for temporary in [project, scene, file(start, "prepare.gd")] { try fm.removeItem(at: temporary) }
}

func clearFinderDisplayMetadata(_ app: URL) {
    // Finder presentation metadata is incompatible with signing a freshly copied bundle.
    func clean(_ item: URL) {
        for name in ["com.apple.FinderInfo", "com.apple.ResourceFork"] {
            _ = removexattr(item.path, name, XATTR_NOFOLLOW)
        }
    }
    clean(app)
    if let entries = fm.enumerator(at: app, includingPropertiesForKeys: nil) {
        for case let item as URL in entries { clean(item) }
    }
}

enum InstallResult { case created, existing }

func install(game: URL, extender: URL, tickets: URL, target: URL, assets: URL,
             progress: (String) -> Void) throws -> InstallResult {
    let contents = file(game, "Contents")
    let pack = file(contents, "Resources/Defilade.pck")
    guard let plist = try? Data(contentsOf: file(contents, "Info.plist")),
          var info = (try? PropertyListSerialization.propertyList(from: plist, format: nil)) as? [String: Any],
          info["CFBundleIdentifier"] as? String == "com.rbgames.defilade.demo",
          info["CFBundleExecutable"] as? String == "Defilade",
          fm.isExecutableFile(atPath: file(contents, "MacOS/Defilade").path), fm.fileExists(atPath: pack.path) else {
        throw SetupError(tr("Choose Defilade.app from the installed Steam demo.", "Wähle Defilade.app aus der installierten Steam-Demo."))
    }
    let dest = target.resolvingSymlinksInPath().standardizedFileURL
    let parent = dest.deletingLastPathComponent()
    let gameFolder = game.resolvingSymlinksInPath().deletingLastPathComponent().standardizedFileURL.path
    guard dest.pathExtension == "app", !parent.pathComponents.contains(where: { $0.hasSuffix(".app") }),
          !dest.path.hasPrefix(gameFolder + "/") else {
        throw SetupError(tr("Choose a separate .app outside the Steam game folder.", "Wähle eine eigene .app außerhalb des Steam-Spielordners."))
    }
    progress(tr("Checking the two mods…", "Die beiden Mods werden geprüft …"))
    var payload = try Mod.extender.read(from: extender)
    payload.merge(try Mod.tickets.read(from: tickets)) { left, _ in left }
    let stats = try fm.attributesOfItem(atPath: pack.path)
    let hashes = try Dictionary(uniqueKeysWithValues: runtimeFiles.map { ($0, digest(try Data(contentsOf: file(assets, $0)))) })
    let identity: [String: Any] = ["version": starterVersion, "game": info["CFBundleShortVersionString"] as? String ?? "",
        "bytes": stats[.size] ?? 0, "modified": (stats[.modificationDate] as? Date)?.timeIntervalSince1970 ?? 0,
        "runtime": hashes, "mods": payload.mapValues(digest)]
    let receipt = try JSONSerialization.data(withJSONObject: identity, options: [.sortedKeys])
    let marker = "Contents/Resources/mod_start/installation.json"
    if fm.fileExists(atPath: dest.path) {
        if (try? Data(contentsOf: file(dest, marker))) == receipt { return .existing }
        throw SetupError(tr("There is already an app at \(dest.path). To update, quit the game, move that app to the Trash in Finder, then run setup again. Your mod profile stays in Application Support.",
                            "Unter \(dest.path) liegt bereits eine App. Zum Aktualisieren das Spiel beenden, diese App im Finder in den Papierkorb legen und den Installer erneut starten. Dein Mod-Profil liegt separat in Application Support."))
    }
    try makeDirectory(parent)
    let tmp = fm.temporaryDirectory
    let sameVolume = (try tmp.resourceValues(forKeys: [.volumeIdentifierKey]).volumeIdentifier as? NSObject)
                    == (try parent.resourceValues(forKeys: [.volumeIdentifierKey]).volumeIdentifier as? NSObject)
    let work = file(sameVolume ? tmp : parent, "defilade-setup-" + UUID().uuidString)
    try fm.createDirectory(at: work, withIntermediateDirectories: false, attributes: [.posixPermissions: 0o700])
    defer { try? fm.removeItem(at: work) }
    let app = file(work, "Defilade-Mods.app")
    progress(tr("Creating your local game copy…", "Die lokale Spielkopie wird erstellt …"))
    do { try run("/bin/cp", ["-cRp", game.path, app.path], timeout: 1200) }
    catch {
        if fm.fileExists(atPath: app.path) { try fm.removeItem(at: app) }
        try fm.copyItem(at: game, to: app)
    }
    let res = file(app, "Contents/Resources")
    let engine = file(app, "Contents/MacOS/Defilade")
    try makeDirectory(file(res, "Base"))
    try fm.moveItem(at: file(res, "Defilade.pck"), to: file(res, "Base/Defilade.pck"))
    for (name, data) in payload {
        let out = file(res, "mod_payload/" + name)
        try makeDirectory(out.deletingLastPathComponent())
        try data.write(to: out, options: .atomic)
    }
    try makeDirectory(file(app, "Contents/MacOS/mods"))
    progress(tr("Preparing the game and mod menu…", "Spiel und Mod-Menü werden eingerichtet …"))
    try prepare(res, engine: engine, assets: assets, work: work)
    info["CFBundleIdentifier"] = "local.defilade.modstarter"
    info["CFBundleName"] = "Defilade Mods"
    info["CFBundleDisplayName"] = "Defilade Mods"
    var environment = info["LSEnvironment"] as? [String: String] ?? [:]
    environment["SteamAppId"] = "5592220"
    environment["SteamGameId"] = "5592220"
    info["LSEnvironment"] = environment
    try PropertyListSerialization.data(fromPropertyList: info, format: .xml, options: 0)
        .write(to: file(app, "Contents/Info.plist"), options: .atomic)
    try receipt.write(to: file(app, marker), options: .atomic)
    progress(tr("Signing and verifying your local app…", "Die lokale App wird signiert und geprüft …"))
    clearFinderDisplayMetadata(app)
    try run("/usr/bin/codesign", ["--force", "--sign", "-", app.path])
    try run("/usr/bin/codesign", ["--verify", "--strict", app.path])
    // Publish only the finished bundle, and never replace someone else's target.
    guard renamex_np(app.path, dest.path, UInt32(RENAME_EXCL)) == 0 else { throw POSIXError(POSIXErrorCode(rawValue: errno) ?? .EIO) }
    return .created
}

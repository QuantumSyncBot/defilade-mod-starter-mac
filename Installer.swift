import AppKit
import UniformTypeIdentifiers

final class InstallerWindow: NSObject, NSApplicationDelegate {
    let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 646, height: 478),
                          styleMask: [.titled, .closable, .miniaturizable], backing: .buffered, defer: false)
    let status = NSTextField(wrappingLabelWithString: "")
    let action = NSButton()
    let spinner = NSProgressIndicator()
    var choices: [URL?] = [nil, nil, nil]
    private var paths: [NSTextField] = []
    private var pickers: [NSButton] = []
    var working = false
    var installed = false
    let links = ["https://store.steampowered.com/app/5246700/Defilade/",
                 "https://www.nexusmods.com/defilade/mods/3?tab=files",
                 "https://www.nexusmods.com/defilade/mods/11?tab=files"]

    func label(_ text: String, _ size: CGFloat, _ weight: NSFont.Weight = .regular) -> NSTextField {
        let field = NSTextField(labelWithString: text)
        field.font = NSFont.systemFont(ofSize: size, weight: weight)
        return field
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        let menu = NSMenu()
        let appMenu = NSMenu()
        appMenu.addItem(withTitle: tr("Quit Mod Starter", "Mod Starter beenden"),
                        action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        let item = NSMenuItem()
        item.submenu = appMenu
        menu.addItem(item)
        NSApp.mainMenu = menu
        choices[0] = findSteamGame()
        build()
        window.center()
        window.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }

    func build() {
        window.title = "Defilade Mod Starter"
        window.isReleasedWhenClosed = false
        let outer = NSStackView()
        outer.orientation = .vertical
        outer.alignment = .leading
        outer.spacing = 12
        outer.translatesAutoresizingMaskIntoConstraints = false
        let content = window.contentView!
        content.addSubview(outer)
        NSLayoutConstraint.activate([
            outer.leadingAnchor.constraint(equalTo: content.leadingAnchor, constant: 28),
            outer.trailingAnchor.constraint(equalTo: content.trailingAnchor, constant: -28),
            outer.topAnchor.constraint(equalTo: content.topAnchor, constant: 24)
        ])
        func row(_ views: [NSView]) -> NSStackView {
            let stack = NSStackView(views: views)
            stack.alignment = .centerY
            stack.spacing = 12
            return stack
        }
        let title = label("Defilade Mod Starter", 28, .bold)
        let subtitle = label(tr("Play Conquest with the ticket freeze on your Mac.",
                                "Spiele Conquest auf deinem Mac mit eingefrorenen Tickets."), 14)
        subtitle.textColor = .secondaryLabelColor
        let heading = NSStackView(views: [title, subtitle])
        heading.orientation = .vertical
        heading.alignment = .leading
        heading.spacing = 4
        let icon = NSImageView()
        icon.image = NSApp.applicationIconImage
        icon.imageScaling = .scaleProportionallyUpOrDown
        icon.widthAnchor.constraint(equalToConstant: 55).isActive = true
        icon.heightAnchor.constraint(equalToConstant: 55).isActive = true
        let header = row([icon, heading])
        outer.addArrangedSubview(header)
        outer.setCustomSpacing(16, after: header)
        let helper = label(tr("Unzip both Nexus downloads, then select their folders below.",
                              "Entpacke beide Nexus-Downloads und wähle unten ihre Ordner."), 13)
        outer.addArrangedSubview(helper)
        let titles = [tr("Defilade Steam demo", "Defilade Steam-Demo"), "DefiladeSE · Mod Menu", "No Ticket Loss · Both Teams"]
        for index in titles.indices {
            let symbol = ["gamecontroller", "square.stack.3d.up", "flag.2.crossed"][index]
            let glyph = NSImageView(image: NSImage(systemSymbolName: symbol, accessibilityDescription: nil) ?? NSImage())
            glyph.contentTintColor = .systemTeal
            glyph.widthAnchor.constraint(equalToConstant: 29).isActive = true
            let field = label("", 12)
            field.lineBreakMode = .byTruncatingMiddle
            field.maximumNumberOfLines = 1
            field.textColor = .secondaryLabelColor
            paths.append(field)
            let group = NSStackView(views: [label(titles[index], 15, .semibold), field])
            group.orientation = .vertical
            group.alignment = .leading
            group.spacing = 3
            group.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
            let site = NSButton(title: index == 0 ? "Steam ↗" : "Nexus ↗", target: self, action: #selector(openSite(_:)))
            site.isBordered = false
            site.contentTintColor = .linkColor
            site.tag = index
            let pick = NSButton(title: tr("Choose…", "Auswählen …"), target: self, action: #selector(choose(_:)))
            pick.tag = index
            pick.bezelStyle = .rounded
            pickers.append(pick)
            let spacer = NSView()
            spacer.setContentHuggingPriority(.init(1), for: .horizontal)
            let line = row([glyph, group, spacer, site, pick])
            line.edgeInsets = NSEdgeInsets(top: 7, left: 12, bottom: 7, right: 12)
            line.wantsLayer = true
            line.layer?.cornerRadius = 9
            line.layer?.backgroundColor = NSColor.controlBackgroundColor.cgColor
            outer.addArrangedSubview(line)
            line.widthAnchor.constraint(equalTo: outer.widthAnchor).isActive = true
            line.heightAnchor.constraint(equalToConstant: 55).isActive = true
        }
        status.font = .systemFont(ofSize: 13)
        status.textColor = .secondaryLabelColor
        status.stringValue = tr("Your modded game will be installed in ~/Applications/Defilade-Mods.app.",
                                "Dein Spiel mit Mods wird unter ~/Applications/Defilade-Mods.app eingerichtet.")
        status.maximumNumberOfLines = 3
        status.setAccessibilityRole(.staticText)
        outer.addArrangedSubview(status)
        status.widthAnchor.constraint(equalTo: outer.widthAnchor).isActive = true
        spinner.style = .spinning
        spinner.controlSize = .small
        spinner.isDisplayedWhenStopped = false
        action.title = tr("Install modded game", "Spiel mit Mods einrichten")
        action.bezelStyle = .rounded
        action.controlSize = .large
        action.target = self
        action.action = #selector(start)
        action.keyEquivalent = "\r"
        let end = row([NSView(), spinner, action])
        outer.addArrangedSubview(end)
        end.widthAnchor.constraint(equalTo: outer.widthAnchor).isActive = true
        refresh()
    }

    func refresh() {
        for (index, url) in choices.enumerated() {
            paths[index].stringValue = url?.lastPathComponent ?? tr("Choose a folder", "Ordner auswählen")
            if index == 0 && url == nil { paths[index].stringValue = tr("Choose Defilade.app", "Defilade.app auswählen") }
            paths[index].toolTip = url?.path
            pickers[index].isEnabled = !working && !installed
        }
        action.isEnabled = !working && choices.allSatisfy { $0 != nil }
    }

    @objc func openSite(_ sender: NSButton) {
        if let url = URL(string: links[sender.tag]) { NSWorkspace.shared.open(url) }
    }

    @objc func choose(_ sender: NSButton) {
        let index = sender.tag
        let panel = NSOpenPanel()
        panel.allowsMultipleSelection = false
        panel.canChooseDirectories = index != 0
        panel.canChooseFiles = index == 0
        panel.treatsFilePackagesAsDirectories = false
        if index == 0 { panel.allowedContentTypes = [.applicationBundle] }
        panel.directoryURL = choices[index]?.deletingLastPathComponent() ??
            (index == 0 ? file(steamApps, "common") : file(home, "Downloads"))
        panel.message = index == 0 ? tr("Select the Steam demo’s Defilade.app.", "Wähle die Defilade.app aus der Steam-Demo.") :
            tr("Select the extracted Nexus folder for ", "Wähle den entpackten Nexus-Ordner für ") + (index == 1 ? "DefiladeSE." : "No Ticket Loss.")
        panel.beginSheetModal(for: window) { answer in
            if answer == .OK, let url = panel.url { self.choices[index] = url; self.refresh() }
        }
    }

    @objc func start() {
        if installed {
            NSWorkspace.shared.openApplication(at: defaultTarget, configuration: .init()) { _, error in
                if let error = error { DispatchQueue.main.async { self.show(error) } }
            }
            return
        }
        guard !working, let game = choices[0], let se = choices[1], let ticket = choices[2],
              let resources = Bundle.main.resourceURL else { return }
        working = true
        refresh()
        window.standardWindowButton(.closeButton)?.isEnabled = false
        spinner.startAnimation(nil)
        DispatchQueue.global(qos: .userInitiated).async {
            let result = Result { try install(game: game, extender: se, tickets: ticket, target: defaultTarget, assets: resources) { message in
                DispatchQueue.main.async { self.status.stringValue = message }
            } }
            DispatchQueue.main.async {
                self.working = false
                self.window.standardWindowButton(.closeButton)?.isEnabled = true
                self.spinner.stopAnimation(nil)
                switch result {
                case .success:
                    self.installed = true
                    self.action.title = tr("Play Defilade Mods", "Defilade Mods spielen")
                    self.status.stringValue = tr("Ready! Keep Steam running. In game, press F9 (or fn + F9) to open the mod menu.",
                                                 "Fertig! Lass Steam laufen. Im Spiel öffnest du das Mod-Menü mit F9 (oder fn + F9).")
                case .failure(let error):
                    self.status.stringValue = tr("Setup stopped. Check the message, then try again.", "Einrichtung angehalten. Prüfe den Hinweis und versuche es erneut.")
                    self.show(error)
                }
                self.refresh()
            }
        }
    }

    func show(_ error: Error) {
        let alert = NSAlert()
        alert.messageText = tr("Mod Starter", "Mod Starter")
        alert.informativeText = error.localizedDescription
        alert.addButton(withTitle: "OK")
        alert.beginSheetModal(for: window)
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { true }
    func applicationShouldTerminate(_ sender: NSApplication) -> NSApplication.TerminateReply { working ? .terminateCancel : .terminateNow }
}

@main
struct StarterMain {
    static func main() {
        let args = Array(CommandLine.arguments.dropFirst())
        if args.first == "--help" || args.first == "--install" {
            let usage = "ModStarter --install --extender FOLDER --tickets FOLDER [--game Defilade.app] [--target Defilade-Mods.app]"
            if args.first == "--help" { print(usage); return }
            do {
                var values: [String: URL] = [:]
                var it = args.dropFirst().makeIterator()
                while let key = it.next() {
                    guard ["--extender","--tickets","--game","--target"].contains(key), let value = it.next(), !value.hasPrefix("--"), values[key] == nil
                    else { throw SetupError(usage) }
                    values[key] = URL(fileURLWithPath: (value as NSString).expandingTildeInPath)
                }
                guard let se = values["--extender"], let ticket = values["--tickets"], let assets = Bundle.main.resourceURL else { throw SetupError(usage) }
                guard let game = values["--game"] ?? findSteamGame() else { throw SetupError("Select the Steam demo with --game.") }
                let target = values["--target"] ?? defaultTarget
                let result = try install(game: game, extender: se, tickets: ticket, target: target, assets: assets) { print($0) }
                print(result == .existing ? "Already installed:" : "Installed:", target.path)
            } catch {
                FileHandle.standardError.write(Data((error.localizedDescription + "\n").utf8))
                exit(1)
            }
        } else {
            let app = NSApplication.shared
            app.setActivationPolicy(.regular)
            let delegate = InstallerWindow()
            app.delegate = delegate
            withExtendedLifetime(delegate) { app.run() }
        }
    }
}

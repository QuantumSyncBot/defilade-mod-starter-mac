<p align="center"><img src="Icon.svg" width="82" height="82" alt=""></p>

# Defilade Mod Starter for Mac

Play a longer Conquest skirmish on Apple Silicon. **No Ticket Loss** keeps both teams’ tickets steady during flag control. This native macOS installer sets up DefiladeSE and the original ticket mod for your Steam demo.

**[Download the Mac installer](https://github.com/QuantumSyncBot/defilade-mod-starter-mac/releases/latest/download/Defilade-Mod-Starter-macOS.zip)** · [Deutsche Anleitung](README.de.md) · [Release notes and checksum](https://github.com/QuantumSyncBot/defilade-mod-starter-mac/releases/latest)

![Select the Steam demo and the two Nexus downloads. Install Defilade Mods.app, then press F9 in the game.](Quickstart.svg)

## Start playing

1. **Get the demo and two mods.** Install and launch the **Defilade Demo** once in Steam, then quit the game and leave Steam running. Download the two mods using **Files → Manual Download** on Nexus. Double-click each ZIP in Finder to extract it. [Steam demo](https://store.steampowered.com/app/5246700/Defilade/) · [DefiladeSE and Mod Menu](https://www.nexusmods.com/defilade/mods/3?tab=files) · [No Ticket Loss (Both Teams)](https://www.nexusmods.com/defilade/mods/11?tab=files)
2. **Open the installer.** Unzip the Mac installer and double-click **Defilade Mod Starter.app**. It finds the Steam demo automatically in standard libraries. Select the extracted DefiladeSE folder and the extracted No Ticket Loss folder. Click **Install modded game**. The download includes the native installer and needs no Python, Homebrew or Xcode.
3. **Play.** Click **Play Defilade Mods**. In the main menu, press **F9** (or **fn + F9** on a MacBook). Open **No Ticket Loss (Both Teams)** and look for **LOADED** and **Freeze Tickets (Both Teams)**. Start a solo Conquest skirmish. For future sessions, open **Defilade-Mods.app** in your home Applications folder.

## What gets installed?

| Location | What you will find |
| --- | --- |
| Your Steam library | The official demo. Launch it through Steam for a regular game. |
| `~/Applications/Defilade-Mods.app` | A separate, locally built game app containing your copy of the demo and five original mod files. |
| `~/Library/Application Support/Defilade-Mods/` | The modded game’s settings, local saves, logs and editable `mods` folder. |

The installer reads your own Steam and Nexus files locally. The public download contains the starter code, icon and license. On APFS, the game copy can share disk blocks with the Steam installation. On another filesystem, allow room for a full copy (about 4 GB for the tested demo).

## If something gets in the way

- **macOS asks about the developer.** This community build is ad-hoc signed and has no Apple notarization. If you have checked the release and trust it, try opening it once, then use **System Settings → Privacy & Security → Open Anyway** if macOS offers that option. Managed Macs may require administrator approval. [Apple’s guide](https://support.apple.com/en-us/102445)
- **The demo is on another disk.** In Steam, open the demo’s **Manage → Browse local files**. Use **Choose…** on the installer’s first row and select the `Defilade.app` in that folder.
- **The installer cannot find a mod.** Select the folder that contains `mods/DefiladeSE` or `DefiladeSE/core` for the extender. For No Ticket Loss, select the folder containing its `mod.json` and `main.gd`. If you extracted several versions together, pick one version’s own folder.
- **The menu is missing.** Check that you opened `Defilade-Mods.app` and try **fn + F9**. The mod profile in the table above contains the game logs.
- **A Steam or mod update arrived.** Quit the modded game. Move the old `~/Applications/Defilade-Mods.app` to the Trash, then run the installer with the updated files. The profile lives separately. The starter refreshes previously installed mod scripts that still match their recorded versions and preserves your edits. To turn off the ticket freeze for a match, untick it in F9.
- **Uninstall.** Quit the modded game and move its app to the Trash. Keep the profile to retain saves and settings. To remove those too, back up anything you want to keep, then remove the profile folder from the table.

## Compatibility

Tested with the **Steam demo 0.1.212**, build **27136715**, **DefiladeSE 1.1.0** and **No Ticket Loss 1.0.0** on an **M2 Pro, macOS 26.5.1**. The test covered the F9 menu and a solo Conquest flag held by each team. The installer targets Apple Silicon and macOS 13 or later. Other macOS versions, the full game, multiplayer and other mods are unverified.

## Build from source

On an Apple Silicon Mac with Xcode Command Line Tools installed, run the following from the repository root.

```sh
bash build.sh
```

The installer ZIP and `SHA256SUMS.txt` appear in `dist/`. For a terminal installation, the executable inside the extracted installer supports `--help`. The app and command line use the same installation code.

## Credits

**RBGames** made Defilade. **P3LAY** created Defilade Script Extender and Mod Menu. **Jim136** created No Ticket Loss (Both Teams). This is an independent community project. The MIT license covers the starter and its artwork. The game and both Nexus downloads retain their respective terms. [MIT license](LICENSE)

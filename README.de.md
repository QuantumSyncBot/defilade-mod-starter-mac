<p align="center"><img src="Icon.svg" width="82" height="82" alt=""></p>

# Defilade Mod Starter für Mac

Du möchtest eine Conquest-Runde ausspielen, auch wenn ein Team die Flaggen hält? **No Ticket Loss** friert die Tickets beider Teams ein. Der native Mac-Installer richtet DefiladeSE und die originale Ticket-Mod für deine Steam-Demo ein.

**[Mac-Installer herunterladen](https://github.com/QuantumSyncBot/defilade-mod-starter-mac/releases/latest/download/Defilade-Mod-Starter-macOS.zip)** · [English guide](README.md) · [Versionshinweise und Prüfsumme](https://github.com/QuantumSyncBot/defilade-mod-starter-mac/releases/latest)

![Steam-Demo und beide Nexus-Downloads auswählen, Defilade Mods.app einrichten und das Mod-Menü mit F9 öffnen.](Quickstart.svg)

## In drei Schritten ins Spiel

1. **Demo und Mods besorgen.** Installiere die **Defilade Demo** über Steam und starte sie einmal. Beende das Spiel und lass Steam geöffnet. Lade auf Nexus die zwei Mods über **Files → Manual Download** herunter. Entpacke beide ZIPs per Doppelklick im Finder. [Steam-Demo](https://store.steampowered.com/app/5246700/Defilade/) · [DefiladeSE und Mod Menu](https://www.nexusmods.com/defilade/mods/3?tab=files) · [No Ticket Loss (Both Teams)](https://www.nexusmods.com/defilade/mods/11?tab=files)
2. **Installer öffnen.** Entpacke den Mac-Installer und öffne **Defilade Mod Starter.app**. Die App erkennt die Demo in den üblichen Steam-Bibliotheken. Wähle den entpackten DefiladeSE-Ordner und den entpackten No-Ticket-Loss-Ordner. Klicke auf **Spiel mit Mods einrichten**. Im fertigen Download ist alles für den Installer enthalten, auch auf einem Mac ohne Python, Homebrew oder Xcode.
3. **Spielen.** Klicke auf **Defilade Mods spielen**. Drücke im Hauptmenü **F9**, am MacBook gegebenenfalls **fn + F9**. Öffne **No Ticket Loss (Both Teams)**. Wenn du **LOADED** und das Häkchen bei **Freeze Tickets (Both Teams)** siehst, kannst du dein Solo-Conquest-Gefecht starten. Beim nächsten Mal reicht ein Doppelklick auf **Defilade-Mods.app** in deinem persönlichen Programme-Ordner.

## Wo liegt was?

| Ort | Inhalt |
| --- | --- |
| Deine Steam-Bibliothek | Die offizielle Demo für den normalen Start über Steam. |
| `~/Applications/Defilade-Mods.app` | Deine lokale Spielkopie mit den fünf Originaldateien der Mods. |
| `~/Library/Application Support/Defilade-Mods/` | Einstellungen, lokale Spielstände, Logs und dein bearbeitbarer `mods`-Ordner. |

Der Installer liest die vorhandene Demo und die entpackten Nexus-Downloads auf deinem Mac. Der öffentliche Download enthält den Starter, sein Icon und die Lizenz. Auf APFS kann die Kopie Speicherblöcke mit der Steam-Version teilen. Auf anderen Dateisystemen solltest du Platz für eine vollständige Kopie einplanen, bei der getesteten Demo rund 4 GB.

## Wenn etwas hakt

- **macOS fragt nach dem Entwickler.** Der Community-Build hat eine lokale Ad-hoc-Signatur und keine Apple-Notarisierung. Wenn du den Release geprüft hast und ihm vertraust, versuche die App einmal zu öffnen. Falls macOS die Option anbietet, findest du **Dennoch öffnen** unter **Systemeinstellungen → Datenschutz & Sicherheit**. Auf verwalteten Macs kann die Freigabe durch einen Administrator erforderlich sein. [Anleitung von Apple](https://support.apple.com/de-de/102445)
- **Deine Demo liegt auf einer anderen Platte.** Öffne in Steam bei der Demo **Verwalten → Lokale Dateien durchsuchen**. Klicke beim ersten Eintrag im Installer auf **Auswählen …** und wähle dort die `Defilade.app`.
- **Ein Mod-Ordner wird nicht erkannt.** Beim Extender brauchst du den entpackten Ordner mit `mods/DefiladeSE` oder dessen Unterordner `DefiladeSE`. Bei der Ticket-Mod liegen `mod.json` und `main.gd` zusammen. Wenn mehrere Versionen im gleichen Ordner liegen, wähle den Unterordner der gewünschten Version.
- **Das Menü fehlt.** Öffne `Defilade-Mods.app` und probiere **fn + F9**. Die Spiel-Logs findest du im Mod-Profil in der Tabelle oben.
- **Steam oder eine Mod hat ein Update.** Beende das Spiel mit Mods. Lege die bisherige `~/Applications/Defilade-Mods.app` im Finder in den Papierkorb und führe den Installer mit den aktuellen Dateien erneut aus. Dein Profil liegt separat. Der Starter aktualisiert seine zuvor installierten Skripte, wenn sie noch der erfassten Version entsprechen, und erhält eigene Änderungen. Für eine Runde mit normalem Ticketverlust kannst du das Häkchen im F9-Menü entfernen.
- **Deinstallieren.** Beende das Spiel und lege die Mod-App in den Papierkorb. Du kannst dein Profil für später behalten. Wenn du auch die Spielstände und Einstellungen löschen möchtest, sichere zuerst, was du behalten willst, und entferne anschließend den Profilordner aus der Tabelle.

## Getestete Kombination

**Steam-Demo 0.1.212**, Build **27136715**, **DefiladeSE 1.1.0** und **No Ticket Loss 1.0.0** auf einem **M2 Pro mit macOS 26.5.1**. Geprüft wurden das F9-Menü und der Ticketstand, wenn jeweils eines der beiden Teams die Flaggen im Solo-Conquest hält. Der Installer wurde für Apple Silicon ab macOS 13 gebaut. Andere macOS-Versionen, die Vollversion, Multiplayer und weitere Mods sind bisher ungetestet.

## Selbst bauen

Auf einem Apple-Silicon-Mac mit installierten Xcode Command Line Tools im Projektordner ausführen.

```sh
bash build.sh
```

In `dist/` liegen anschließend das Installer-ZIP und die Datei `SHA256SUMS.txt`. Das Programm im entpackten Installer zeigt mit `--help` die Optionen für die Terminal-Installation an.

## Credits

Defilade stammt von **RBGames**, Defilade Script Extender und Mod Menu von **P3LAY**, No Ticket Loss (Both Teams) von **Jim136**. Dieses Projekt ist ein unabhängiger Community-Starter. Für seinen Code und seine Grafiken gilt MIT. Für Spiel und Mods gelten die Bedingungen der jeweiligen Autoren. [MIT-Lizenz](LICENSE)

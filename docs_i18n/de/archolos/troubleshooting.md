# Fehlerbehebung

Ein PowerShell-Skript für die **Steam-Version** von Archolos. Es findet fehlende Dateien und Dateien, die nicht in den Spielordner gehören,
führt dich durch die Einrichtung, die die Entwickler des Spiels empfehlen, und installiert Union-Plugins und den DirectX-11-Renderer.

!!! info "Fan-Tool"
    Gemacht von HRY, einem Fan, nicht von den Entwicklern des Spiels. Ohne dein Ja ändert sich nichts, und keine Spieldatei
    wird gelöscht: Alles, was verschoben oder ersetzt wird, landet in `TheChroniclesOfMyrtana_removed` neben dem Spielordner.

## Ausführen

Drücke ++win+r++, gib `powershell` ein und drücke ++enter++. Das öffnet **Windows PowerShell**, PowerShell 7 funktioniert nicht.
Füge diesen Befehl mit ++ctrl+v++ ein und drücke ++enter++:

```powershell
irm https://made-by-hry.github.io/Gothic-Stash/assets/sources/archolos_troubleshooting/ArcholosTroubleshooting.ps1 | iex
```

!!! tip "Die Ausführung von Skripts ist auf diesem System deaktiviert?"
    Windows führt nur PowerShell-Skriptdateien aus, die seine Ausführungsrichtlinie erlaubt, standardmäßig oft keine.
    Den Befehl oben betrifft das nicht, weil er den Text des Skripts ausführt und keine Datei. Eine heruntergeladene `.ps1` schon:
    Erlaube Skripte nur für das offene PowerShell-Fenster, nach dem Schließen ist nichts verändert:

    ```powershell
    Set-ExecutionPolicy -Scope Process Bypass -Force
    ```

    Wenn Windows meldet, dass die intelligente App-Steuerung das Skript blockiert hat, siehe [Empfohlene Einrichtung](#empfohlene-einrichtung).

Das Skript findet das Spiel in deinen Steam-Bibliotheken und fragt zuerst nach seiner Sprache: Deutsch, Englisch oder Polnisch.
Es schlägt die Sprache vor, die dein Spiel in Steam hat (sonst die von Windows), meist reicht also Enter:

```
Sprache dieses Skripts:
  1. Deutsch (empfohlen, weil dein Spiel in dieser Sprache ist)
  2. English
  3. Polski
```

Dann prüft es das Spiel und zeigt ein Menü:

```
Was möchtest du tun?
  1. Spieldateien prüfen
  2. Unerwartete Dateien aus dem Spielordner verschieben
  3. Empfohlene Einrichtung der Spielautoren, Schritt für Schritt
  4. Von HRY empfohlene Extras: Plugins und DirectX-11-Renderer
  5. Weitere Optionen: Sprachen, andere Plugins, Deinstallation
```

Um gleich Optionen anzugeben, z. B. eine Vorschau der Bereinigung auf Deutsch, nutze diese Form:

```powershell
& ([scriptblock]::Create((irm https://made-by-hry.github.io/Gothic-Stash/assets/sources/archolos_troubleshooting/ArcholosTroubleshooting.ps1))) -Cleanup -WhatIf -ScriptLanguage German
```

??? note "Aus einer heruntergeladenen Datei ausführen"
    1. Lade [ArcholosTroubleshooting.ps1](../assets/sources/archolos_troubleshooting/ArcholosTroubleshooting.ps1)
       in den Spielordner herunter (Steam: Rechtsklick auf das Spiel > Verwalten > Lokale Dateien durchsuchen).
       Übersetzungen und Plugin-Liste lädt das Skript von dieser Seite.
    2. Klicke in die Adressleiste dieses Ordnerfensters, gib `powershell` ein und drücke ++enter++.
    3. Erlaube Skripte nur für dieses Fenster (siehe den Tipp oben) und starte das Skript:

    ```powershell
    Set-ExecutionPolicy -Scope Process Bypass -Force
    .\ArcholosTroubleshooting.ps1
    ```

## Was gemeldet wird

| Meldung | Bedeutung | Lösung |
|---|---|---|
| `MISSING` | Das Spiel sollte diese Datei haben | Steam: Eigenschaften > Installierte Dateien > Dateien auf Fehler überprüfen |
| `UNEXPECTED` | Ein Mod, ein Überbleibsel oder eine vom Spiel erstellte Datei | Menüpunkt 2 oder `-Cleanup` |

- Schließe das Spiel vor einer Bereinigung. Sie verschiebt auch absichtlich hinzugefügte Mods. Behalte sie mit
  `-Ignore 'Data\Plugins\zUtilities.vdf'` (`*` passt auf alles).
- Logs, Absturzberichte und `Data\$Templates$` entstehen bei jedem Spielstart. Sie sind kein Problem.
- Um eine Bereinigung rückgängig zu machen, kopiere die Dateien aus `TheChroniclesOfMyrtana_removed\<Datum>` zurück in den Spielordner.
- Die Prüfung vergleicht nur Dateinamen, eine beschädigte Datei mit dem richtigen Namen bemerkt sie nicht.

## Empfohlene Einrichtung

Menüpunkt 3 (`-Steps`) geht durch, worum die Entwickler bitten, zeigt, was es auf deinem PC findet, und bietet bei jedem Schritt Hilfe an:

1. Installiere das Spiel komplett neu (sichere vorher deine Spielstände). Oder ohne erneuten Download: unerwartete Dateien verschieben und das Spiel in Steam überprüfen.
2. Füge Union nicht selbst hinzu, Version 2.0 enthält es bereits.
3. Füge `KmLib.dll`, `Gothic2.exe` und den Spielordner zu den Ausschlüssen von Windows Defender hinzu.
4. Schalte die intelligente App-Steuerung (Smart App Control) aus: Windows-Sicherheit > App- & Browsersteuerung >
   Einstellungen für intelligente App-Steuerung. Wieder einschalten geht eventuell nur nach einem Zurücksetzen von Windows.
5. Installiere [Microsoft Visual C++ Redistributable All-in-One](https://github.com/abbodi1406/vcredist/releases/tag/v0.107.0) neu.
6. Stelle sicher, dass deine Sprache verfügbar ist, siehe [Sprachen](#sprachen).

Die Schritte 3 und 5 ändern den ganzen PC, deshalb fragt Windows bei jedem nach Administratorrechten.

## Plugins und Renderer

Menüpunkt 4 (`-RecommendedExtras`) installiert, was HRY empfiehlt. Es wurde mit Archolos getestet, stammt aber nicht von den Entwicklern.
Bring das Spiel zuerst ohne diese Extras zum Laufen.

| Extra | Was es macht |
|---|---|
| `Union_MarvinHelper` | Erweitert die Konsole und den Marvin-Modus |
| `Union_QuickLoot` | Plündern, ohne das Inventar zu öffnen |
| `zUtilities` | Viele Spieloptionen, im Spielmenü einstellbar |
| `GD3D11-RB` | [DirectX-11-Renderer](https://github.com/Rebrond/GD3D11-RB/releases/latest), gemacht für Archolos |

Weitere Optionen (Punkt 5) installiert andere Plugins von [sefaris.eu](https://sefaris.eu/union/plugins) und entfernt, was das
Skript installiert hat. Zum Aktualisieren einfach erneut installieren. Plugins führen eigenen Code im Spiel aus: Das Skript prüft,
dass ein Download von Sefaris oder GitHub kommt, kann aber nicht sagen, ob ein Plugin sicher ist oder mit Archolos funktioniert.

## Sprachen

Nicht jede Sprache gibt es in jedem Steam-Branch. Weitere Optionen > 1 (`-Language`) zeigt den aktuellen Stand. Stand 22. Dezember 2026:

| Sprache | Wo spielbar |
|---|---|
| Polnisch, Englisch, Deutsch, Tschechisch, Ungarisch | Standard-Branch |
| Spanisch, Italienisch, Russisch, Ukrainisch | Branch `crowdin` |
| Lateinamerikanisches Spanisch | Branch `v1.2.11`, die alte Version |
| Französisch | Nicht verfügbar |

Den Branch wechselst du in Steam unter Eigenschaften > Spielversionen & Betas, die Sprache unter Eigenschaften > Allgemein.
Das Skript öffnet nur diese Eigenschaften für dich.

## Optionen

Jeder Menüpunkt ist auch eine Option. Hänge sie an den Befehl aus [Ausführen](#ausfuhren) an, gern auch mehrere:

| Option | Was sie macht |
|---|---|
| `-Cleanup` | Verschiebt unerwartete Dateien aus dem Spielordner |
| `-WhatIf` | Vorschau der anderen Optionen, ohne etwas zu ändern |
| `-Steps` | Die empfohlene Einrichtung, Schritt für Schritt |
| `-RecommendedExtras [all]` | Von HRY empfohlene Plugins und der Renderer |
| `-Plugins [Namen]` | Installiert Union-Plugins, `rec` für die empfohlenen |
| `-Renderer`, `-RendererPlugins [Namen]` | Installiert den Renderer, ohne oder mit seinen optionalen Plugins |
| `-Uninstall <Namen>` | Entfernt vom Skript installierte Plugins oder den Renderer, `all` für alles |
| `-RestoreSystem` | Stellt den Ordner `System` aus einer `system.zip` im Spielordner wieder her |
| `-Language [Name]` | Sprachen des Spiels in den einzelnen Branches und wie man wechselt |
| `-ScriptLanguage <Name>` | Sprache des Skripts: `German`, `English` oder `Polish`, ohne Nachfrage |
| `-Ignore <Pfade>` | Dateien, die in diesem Durchlauf unangetastet bleiben |
| `-GameDir <Pfad>` | Spielordner, falls er nicht automatisch gefunden wird |
| `-Help` | Alle Optionen mit Beispielen |

Mit jeder anderen Option als `-ScriptLanguage` fragt das Skript nicht nach der Sprache und nimmt die vorgeschlagene.
`-Help` und das Log sind immer auf Englisch, damit andere dir helfen können. Das Log liegt in
`%LOCALAPPDATA%\ArcholosTroubleshooting` oder neben dem Skript, wenn es aus einer heruntergeladenen Datei gestartet wurde.

Klappt es immer noch nicht? Schau in die [Technische FAQ](technical_faq.md) oder nutze die [empfohlene Konfiguration](custom_config.md).

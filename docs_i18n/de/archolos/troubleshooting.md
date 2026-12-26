# Fehlerbehebung

Archolos startet nicht, stürzt ab oder sieht falsch aus? Dieses Skript prüft dein Spiel **von Steam oder GOG** und hilft dir, es zu reparieren.
Es kann auch Plugins, Renderer und Werkzeuge für bessere Grafik und Steuerung installieren.

!!! info "Fan-Tool"
    Gemacht von HRY, einem Fan, nicht von den Spielautoren. Am Spiel ändert sich nichts, bis du es im Menü auswählst,
    und keine Spieldatei wird gelöscht: Alles, was verschoben oder ersetzt wird, landet in einem [Sicherungsordner](#anderungen-ruckgangig-machen).

## Skript starten

Schließe zuerst das Spiel. Nutze dann einen dieser zwei Wege. Beide starten dasselbe Skript.

### Mit einem Befehl (empfohlen)

Du musst nichts von Hand herunterladen und bekommst immer die neueste Version.

1. Drücke ++win+r++, gib `powershell` ein und drücke ++enter++.
2. Kopiere diesen Befehl, füge ihn mit ++ctrl+v++ in das neue Fenster ein und drücke ++enter++:

    ``` { .powershell .wrap }
    irm https://made-by-hry.github.io/Gothic-Stash/assets/sources/archolos_troubleshooting/ArcholosTroubleshooting.ps1 | iex
    ```

!!! warning "Blockiert uBlock Origin die Kopierschaltfläche?"
    Dann warnt es vor einem „ClickFix“-Angriff und kopiert nichts. ClickFix ist ein Betrug: Eine Website bringt Leute dazu, einen Befehl
    einzufügen, der Schadsoftware installiert. Der Befehl oben hat dieselbe Form, denn er lädt ein Skript aus dem Internet und führt es
    sofort aus. uBlock Origin kann nicht erkennen, ob dieses Skript gut oder böse ist.

    Führe so einen Befehl also nur aus, wenn du der Seite vertraust, von der er stammt:

    - **Du vertraust dieser Seite:** Markiere den Befehl mit der Maus und kopiere ihn mit ++ctrl+c++.
    - **Du bist dir nicht sicher:** [Lade das Skript herunter](#mit-einer-heruntergeladenen-datei) und sieh dir die Datei an, bevor du sie startest.

### Mit einer heruntergeladenen Datei

So kannst du das Skript vorher lesen oder es behalten.

1. Lade das Skript herunter, zum Beispiel in deinen Ordner Downloads:

    [ArcholosTroubleshooting.ps1](../assets/sources/archolos_troubleshooting/ArcholosTroubleshooting.ps1){ .md-button download="ArcholosTroubleshooting.ps1" }

2. Öffne den Ordner mit der Datei. Klicke in die Adressleiste des Ordnerfensters, gib `powershell` ein und drücke ++enter++.
3. Kopiere diese zwei Zeilen, füge sie mit ++ctrl+v++ in das neue Fenster ein und drücke ++enter++.
   Die erste Zeile erlaubt Skripte, aber nur in diesem Fenster:

    ```powershell
    Set-ExecutionPolicy -Scope Process Bypass -Force
    .\ArcholosTroubleshooting.ps1
    ```

### Wenn es nicht startet

| Problem | Lösung |
|---|---|
| Es wird etwas anderes eingefügt als der Befehl | uBlock Origin hat die Kopierschaltfläche blockiert, [siehe oben](#mit-einem-befehl-empfohlen) |
| Es meldet, dass es Windows PowerShell 5.1 braucht | Du bist in PowerShell 7. Drücke ++win+r++, gib `powershell` ein und starte das Skript dort |
| „Die Ausführung von Skripts ist auf diesem System deaktiviert“ | Das betrifft nur die heruntergeladene Datei. Führe beide Zeilen aus Schritt 3 im selben Fenster aus |
| Es startet eine alte Version | Lösche die alte Datei, bevor du das Skript noch einmal herunterlädst |
| Smart App Control blockiert es | Entscheide zuerst über [Schritt 4 der empfohlenen Einrichtung](#empfohlene-einrichtung) |
| Es kann etwas nicht herunterladen | Prüfe deine Internetverbindung und ob eine Firewall PowerShell blockiert |

## Was du auswählst

Das Skript fragt zuerst nach seiner eigenen Sprache: Deutsch, Englisch oder Polnisch. Enter nimmt die vorgeschlagene.
Dann findet es das Spiel, prüft seine Dateien und zeigt dieses Menü. Gib eine Nummer ein und drücke ++enter++:

```
Was möchtest du tun?
  1. Spieldateien prüfen
  2. Empfohlene Einrichtung der Spielautoren, Schritt für Schritt
  3. Von HRY empfohlene Extras: Plugins, DirectX-11-Renderer und Einstellungen
  4. Weitere Optionen: Sprachen, andere Plugins, Werkzeuge, Deinstallation
  5. Unerwartete Dateien aus dem Spielordner verschieben
```

Punkt 5 gibt es nur, wenn die Prüfung unerwartete Dateien gefunden hat. Auf dieser Seite bedeutet **4 → 2**: Wähle 4 im Menü und
dann 2 im nächsten.

| Dein Problem oder Ziel | Auswahl | Details |
|---|---|---|
| Das Spiel startet nicht oder stürzt ab | **2** | [Empfohlene Einrichtung](#empfohlene-einrichtung) |
| Das Spiel bricht mit „Access Violation“ ab | **2**, dann **4 → 10** | [DEP und High DPI](#dep-und-high-dpi) |
| Das Spiel findet `GOTHIC.DAT` nicht | **4 → 1** | [Sprachen des Spiels](#sprachen-des-spiels) |
| Das Bild ist unscharf oder zu groß für den Bildschirm | **4 → 10** | [DEP und High DPI](#dep-und-high-dpi) |
| Die Auflösung oder andere Einstellungen bleiben nicht erhalten | **1** | [Einstellungen bleiben nicht erhalten](#einstellungen-bleiben-nicht-erhalten) |
| Deine Einstellungen sind kaputt | **3 → 6** | [Basiseinstellungen](#basiseinstellungen) |
| Vielleicht fehlen Dateien, oder von Mods ist etwas übrig | **1** | [Spieldateien prüfen](#spieldateien-prufen) |
| Die Maus lässt sich schwer steuern, oder Alt+Tab macht Probleme | **4 → 6** | [GRawInput](#grawinput) |
| Du willst bessere Grafik, oder dein Renderer macht Probleme | **4 → 4** | [Renderer](#renderer) |
| Du hast einen DirectX-11-Renderer und eine AMD-Grafikkarte | **4 → 6** | [DXVK](#dxvk) |
| Du willst alles, was HRY empfiehlt | **3** | [Empfohlene Extras](#empfohlene-extras) |
| Du willst Plugins hinzufügen oder aktualisieren | **4 → 2** | [Plugins](#plugins) |
| Du willst in einer anderen Sprache spielen | **4 → 1** | [Sprachen des Spiels](#sprachen-des-spiels) |
| Du willst entfernen, was das Skript installiert hat | **4 → 7** | [Änderungen rückgängig machen](#anderungen-ruckgangig-machen) |
| Das Skript findet das Spiel nicht oder das falsche | **4 → 8** | Gib den vollständigen Pfad des Spielordners ein |

## Empfohlene Einrichtung

**Menü: 2.** Darum bitten die Spielautoren. Das Skript zeigt, was es auf deinem PC findet, und bietet bei jedem Schritt Hilfe an.
Enter überspringt einen Schritt.

1. **Installiere das Spiel vollständig neu.** Kopiere vorher deine Spielstände an einen anderen Ort. Um den großen Download zu
   vermeiden, kann das Skript stattdessen unerwartete Dateien verschieben, und Steam oder GOG Galaxy repariert den Rest nach Schritt 3.
2. **Füge Union nicht selbst hinzu.** Version 2.0 des Spiels enthält es bereits.
3. **Füge das Spiel zu den Ausschlüssen von Windows Defender hinzu.** Du wählst, was er nicht mehr prüft und blockiert:
   den ganzen Spielordner, wie von den Autoren gewünscht, oder nur die Programmdateien des Spiels. Das zweite ist sicherer,
   weil Plugins und Renderer, die du später hinzufügst, weiterhin geprüft werden.
4. **Schalte Smart App Control aus:** Windows-Sicherheit > App- und Browsersteuerung > Einstellungen für Smart App Control > Aus.
   Das Skript öffnet nur die Seite.
5. **Installiere die Visual-C++-Bibliotheken neu**, mit dem
   [All-in-One-Paket](https://github.com/abbodi1406/vcredist/releases/tag/v0.107.0). Es ist von abbodi1406, nicht von Microsoft.
6. **Stelle sicher, dass das Spiel deine Sprache hat.** Siehe [Sprachen des Spiels](#sprachen-des-spiels).

!!! tip "Probiere das Spiel nach Schritt 3 aus"
    Bei manchen Spielern hat der Ausschluss gereicht. Das Skript fragt, ob das Spiel jetzt läuft, und hört dann auf.

!!! warning "Die Schritte 4 und 5 ändern den ganzen PC"
    Smart App Control lässt sich eventuell nur durch Zurücksetzen von Windows wieder einschalten.

Die Schritte 3 und 5 brauchen Administratorrechte. Windows fragt dich danach, starte das Skript also nicht als Administrator.

## Spieldateien prüfen

**Menü: 1.** Das macht das Skript auch bei jedem Start.

| Meldung | Bedeutung | Was du tun kannst |
|---|---|---|
| `FEHLT` | Das Spiel sollte diese Datei haben | Lass das Spiel von Steam oder GOG Galaxy reparieren, siehe unten |
| `UNERWARTET` | Gehört nicht zum Spiel: eine Mod oder ein Überrest | Nichts, wenn das Spiel läuft. Sonst Menüpunkt 5 |

- **Reparieren in Steam:** Rechtsklick auf das Spiel > Eigenschaften > Installierte Dateien > Dateien auf Fehler überprüfen.
- **Reparieren in GOG Galaxy:** Schaltfläche neben Spielen > Installation verwalten > Überprüfen / Reparieren.
- **Punkt 5 verschiebt auch Mods, die du selbst hinzugefügt hast.** Spielstände und Extras, die dieses Skript installiert hat, bleiben.
- „Vom Spiel erstellt“ zählt Protokolle und ähnliche Dateien. Sie sind normal.
- Die Prüfung vergleicht Namen, bemerkt also keine beschädigte Datei mit dem richtigen Namen. Nur bei der Steam-Version nennt sie auch
  Programmdateien in `System`, die ersetzt wurden.

**Sicherung des Ordners `System` (nur Steam):** Wenn nichts fehlt oder ersetzt wurde, bietet Punkt 1 an, den sauberen Ordner als
`system.zip` zu sichern. Sag Ja, außer du glaubst, dass Dateien darin geändert wurden. Wenn später eine Mod etwas kaputt macht, stellt
**4 → 11** ihn wieder her.

### Einstellungen bleiben nicht erhalten

Du änderst die Auflösung, und beim nächsten Start ist die alte wieder da? Dann kann das Spiel seine Einstellungen vielleicht nicht
speichern. Die Prüfung meldet es, wenn sie bei `Gothic.ini`, `SystemPack.ini` oder der `UserSettings.ini` des Renderers so etwas findet:

| Meldung | Was du tun kannst |
|---|---|
| Schreibgeschützt | Das Skript fragt, ob es den Schreibschutz ausschalten soll. Sag Ja, außer du schützt damit selbst deine Einstellungen |
| Kein Schreibzugriff | Rechtsklick auf den Spielordner > Eigenschaften > Sicherheit > Bearbeiten > Benutzer > Ändern > Zulassen |

Starte das Skript dafür nicht als Administrator, sonst hat es vielleicht Schreibzugriff, wo das Spiel keinen hat.

## DEP und High DPI

**Menü: 4 → 10.** Zwei Einstellungen von Windows für `Gothic2.exe`. Sie gehören nicht zur Einrichtung der Spielautoren, und die meisten
brauchen sie nicht. Das Skript zeigt beide und bietet nur an, was auf deinem PC etwas ändert.

| Einstellung | Wann sie wichtig ist | Was das Skript tun kann |
|---|---|---|
| DEP, ein Speicherschutz | Das Spiel bricht mit „Access Violation“ ab | DEP für das Spiel ausschalten oder dir zeigen, wo das in Windows geht. Nur wenn das Spiel abstürzt, denn danach ist es weniger geschützt |
| High DPI | Das Bild ist unscharf oder zu groß für den Bildschirm | Verhindern, dass Windows das Spiel vergrößert |

Zum Rückgängigmachen wählst du dasselbe noch einmal. Wenn du den Spielordner verschiebst, musst du es neu einstellen.

## Empfohlene Extras

**Menü: 3.** Das empfiehlt HRY zum Spielen. Alles wurde mit Archolos getestet, ist aber nicht von den Spielautoren.
Bring das Spiel zuerst ohne Extras zum Laufen, damit du weißt, woher ein späteres Problem kommt.

| Extra | Was es macht |
|---|---|
| `Union_MarvinHelper` | Erweitert die Konsole und den Marvin-Modus |
| `Union_QuickLoot` | Plündert, ohne das Inventar zu öffnen |
| `zUtilities` | Viele Spieloptionen, im Spielmenü einstellbar |
| [`GRawInput`](#grawinput) | Nimmt Maus- und Tastatureingaben direkt von Windows |
| [`GD3D11-RB`](#renderer) | DirectX-11-Renderer |
| [Basiseinstellungen](#basiseinstellungen) | Ersetzen deine Einstellungen durch einen sicheren Ausgangspunkt |

Dann wählst du aus, was du möchtest:

```
  1. Alles: Plugins, GRawInput, Renderer und Basiseinstellungen
  2. Alles außer den Basiseinstellungen
  3. Nur die Plugins
  4. Nur GRawInput
  5. Nur den Renderer
  6. Nur die Basiseinstellungen
```

Zum Aktualisieren wählst du später dasselbe noch einmal. HRY empfiehlt auch [DXVK](#dxvk), vor allem für AMD-Grafikkarten.
Es läuft nicht auf jedem PC, deshalb installierst du es getrennt.

### Basiseinstellungen

**Menü: 3 → 6.** Das sind die Dateien, auf denen die Seite [Benutzerdefinierte Konfiguration](custom_config.md) aufbaut. Sie ersetzen
`Gothic.ini`, `SystemPack.ini` und, wenn du einen DirectX-11-Renderer hast, dessen `UserSettings.ini`.

- **Alles, was du eingestellt hast, wird zurückgesetzt**, auch Tasten, Lautstärke und Plugins. Deine alten Dateien kommen in den
  [Sicherungsordner](#anderungen-ruckgangig-machen).
- **Du wählst die polnische, englische oder deutsche Version.** Sie unterscheiden sich in den Einstellungen für Sprache und Tastatur.
  Die englische ist für alle anderen Sprachen. Wenn du auf Englisch mit deutscher Tastatur spielst, nimm die deutsche.
- Die Auflösung ist dann 1920x1080. Du kannst sie im Spiel ändern.
- Wenn du die Einstellungen selbst wählen willst, nutze stattdessen die [Benutzerdefinierte Konfiguration](custom_config.md).

## Renderer

**Menü: 4 → 4.** Renderer laufen nicht auf jedem PC gleich gut. Wenn einer Probleme macht, probiere einen anderen:

| Renderer | Info |
|---|---|
| [`GD3D11-RB`](https://github.com/Rebrond/GD3D11-RB/releases) | **Empfohlen von HRY**, mit Archolos getestet. Von Rebrond. Laut Autor haben KI-Werkzeuge bei den Änderungen geholfen |
| [`GD3D11-SaiyansKing`](https://github.com/SaiyansKing/GD3D11/releases) | Von SaiyansKing. GD3D11-RB basiert darauf |
| [`GD3D11-kirides`](https://github.com/kirides/GD3D11/releases) | Von kirides. Umgeht einen [Absturz beim Speichern](https://github.com/kirides/GD3D11/issues/614) in Archolos 2.0 |
| [`GD3D11-fyryNy`](https://github.com/fyryNy/GD3D11/releases) | Von fyryNy |
| [`LegacyAltRenderer`](https://github.com/SaiyansKing/Gothic-LegacyAltRenderer/releases) | Von SaiyansKing. **Kein DirectX 11**, sondern eine [Alternative](#ohne-directx-11), wenn keiner der anderen funktioniert |

Von den DirectX-11-Renderern hat HRY nur den ersten getestet.

- Es kann nur ein Renderer installiert sein. Deine Auswahl ersetzt den alten, aber erst nach dem Herunterladen und Prüfen.
- Du bekommst immer die neueste Version, auch wenn es eine Testversion ist. Zum Aktualisieren wählst du denselben noch einmal.
- Wenn die Grafik nach einer Änderung nicht stimmt, lösche `System\GD3D11\UserSettings.ini`.
- GD3D11-RB hat optionale Plugins. Mit **4 → 5** wählst du sie aus.

### Ohne DirectX 11

Wenn kein DirectX-11-Renderer funktioniert, empfiehlt HRY den `LegacyAltRenderer`. Er öffnet beim Start des Spiels ein Fenster, in dem du
auswählst, womit es läuft. **HRY empfiehlt dort DirectX12**, das Windows 10 oder 11 braucht.

Stelle die Auflösung in `System\Gothic.ini` ein, mit `zVidResFullscreenX` und `zVidResFullscreenY`. Wenn du sie im Spiel änderst, kann der
Bildschirm schwarz bleiben.

## Plugins

**Menü: 4 → 2.** Zeigt eine Liste mit Union-Plugins von [sefaris.eu](https://sefaris.eu/union/plugins). Antworte mit Nummern oder Namen
oder mit `rec` für alle empfohlenen. Zum Aktualisieren installierst du ein Plugin noch einmal.

**Einstellungen von HRY** für zUtilities, Union_QuickLoot, Union_MarvinHelper und zGamePad sind optional: **4 → 3** trägt sie in `Gothic.ini` ein.

!!! warning "Plugins und Werkzeuge führen im Spiel eigenen Code aus"
    Das Skript prüft, woher ein Download kommt. Es kann nicht sagen, ob ein Plugin sicher ist oder mit Archolos funktioniert.
    Getestet wurden nur die empfohlenen.

## Werkzeuge

**Menü: 4 → 6.** Zwei Werkzeuge, die HRY empfiehlt. Sie sind keine Union-Plugins. Zum Aktualisieren installierst du ein Werkzeug noch einmal.

### GRawInput

[GRawInput](https://github.com/SaiyansKing/GRawInput/releases) nimmt Maus- und Tastatureingaben direkt von Windows. Es hilft bei schnellen
Mäusen, Alt+Tab und Overlays. Wenn die Maus damit zu schnell oder zu langsam ist, ändere `SpeedMultiplierX` und `SpeedMultiplierY` in
`System\GRawInput.ini`.

### DXVK

[DXVK](https://github.com/doitsujin/dxvk/releases) lässt einen DirectX-11-Renderer über Vulkan laufen. Laut HRY ist das für AMD-Grafikkarten
meist am besten. **Ohne einen [DirectX-11-Renderer](#renderer) bewirkt es nichts**, also installiere den zuerst.

Das Skript zeigt deine Grafikkarte mit der Vulkan-Version ihres Treibers. Wähle eine passende Version von DXVK:

| DXVK | Braucht | Für welche Grafikkarten |
|---|---|---|
| 3, neueste Version | Vulkan 1.4 | Neue. Für die Radeon RX 5000 und 6000 empfehlen die Autoren Version 2 |
| 2.7.1 | Vulkan 1.3 | Auch für die Radeon RX 5000 und 6000, aber nicht für die RX 400, RX 500 und Vega |
| 2.6.2 | Vulkan 1.3 | Auch für die Radeon RX 400, RX 500 und Vega |
| 1.10.3 | Vulkan 1.1 | Ältere |

- Wenn eine Version Probleme macht, probiere eine ältere. Sie ersetzt die vorhandene.
- **Das Spiel startet nicht oder sieht falsch aus?** Entferne DXVK mit **4 → 7**. Es läuft nicht auf jedem PC, und seine Autoren
  [unterstützen Windows nicht offiziell](https://github.com/doitsujin/dxvk/wiki/Windows).

## Sprachen des Spiels

**Menü: 4 → 1.** Nicht jede Sprache gibt es auf jedem Steam-Zweig (Branch). Das Skript zeigt den aktuellen Stand und die Schritte zum Wechseln.
Wenn das Spiel meldet, dass es `GOTHIC.DAT` nicht findet, kann eine Sprache ohne Dateien der Grund sein. Stand 22. Dezember 2026:

| Sprache | Wo spielbar auf Steam |
|---|---|
| Polnisch, Englisch, Deutsch, Tschechisch, Ungarisch | Basiszweig |
| Spanisch, Italienisch, Russisch, Ukrainisch | Zweig `crowdin` |
| Spanisch (Lateinamerika) | Zweig `v1.2.11`, die alte Version ohne das 2.0-Update |
| Französisch | Nicht verfügbar |

- **Zweig in Steam wechseln:** Rechtsklick auf das Spiel > Eigenschaften > Spielversionen und Betas. Sichere vorher deine Spielstände,
  weil ein Spielstand in einer anderen Version vielleicht nicht funktioniert.
- **Sprache in Steam wechseln:** Eigenschaften > Allgemein.
- **GOG** hat die fünf Sprachen der ersten Zeile: Schaltfläche neben Spielen > Installation verwalten > Konfigurieren > Sprache.

## GOG-Version

Plugins, Renderer, Werkzeuge und Einstellungen funktionieren wie bei Steam. Das ist anders:

- **Für die Prüfung braucht das Skript eine Dateiliste von GOG.** Sie ist kleiner als 1 MB, und das Skript fragt vor dem Download.
- **GOG hat nicht für jede Version eine Liste.** Das Skript nimmt dann die der neuesten Version. Es zeigt dir nur die
  Unterschiede und verschiebt keine Dateien.
- Das Skript kann GOG Galaxy nicht öffnen, sagt dir aber, wo du klicken musst.
- Es kann die Spieldateien nicht mit den Originalen vergleichen und bietet keine `system.zip` an.
- Wenn du beide Versionen hast, nimmt das Skript die von Steam. Für die andere wählst du **4 → 8**.

Die GOG-Unterstützung wurde mit der echten Dateiliste von GOG getestet, aber noch nicht mit einer echten Installation.

## Änderungen rückgängig machen

**Plugins, Werkzeuge oder der Renderer:** **4 → 7** entfernt sie und stellt die ersetzten Dateien wieder her. Mach das zuerst.

**DEP und High DPI:** **4 → 10** bietet an, rückgängig zu machen, was eingestellt ist.

**Alles andere** liegt in einem Sicherungsordner neben dem Spielordner, zum Beispiel `TheChroniclesOfMyrtana_removed\<Datum>`.
Kopiere den Inhalt dieser Ordner zurück in den Spielordner:

| Ordner | Was darin ist |
|---|---|
| `unexpected` | Dateien, die aus dem Spielordner verschoben wurden |
| `overwritten` | Deine alten Einstellungen und Dateien, die beim Wiederherstellen von `System` ersetzt wurden |
| `replaced` | Dateien, die ein Plugin, Werkzeug oder Renderer ersetzt hat. **4 → 7** stellt sie wieder her |
| `uninstalled` | Dateien der Plugins, Werkzeuge und Renderer, die du entfernt hast |

**Ausschlüsse in Windows Defender:** Windows-Sicherheit > Viren- & Bedrohungsschutz > Einstellungen verwalten >
Ausschlüsse hinzufügen oder entfernen.

## Befehlszeilenoptionen

Mit dem Menü brauchst du sie nicht. Um Optionen anzugeben, nutze diese längere Form des Befehls und hänge sie am Ende an.
Dieses Beispiel zeigt auf Deutsch, welche Dateien verschoben würden:

``` { .powershell .wrap }
& ([scriptblock]::Create((irm https://made-by-hry.github.io/Gothic-Stash/assets/sources/archolos_troubleshooting/ArcholosTroubleshooting.ps1))) -Cleanup -WhatIf -ScriptLanguage German
```

Dasselbe mit der [heruntergeladenen Datei](#mit-einer-heruntergeladenen-datei):

```powershell
.\ArcholosTroubleshooting.ps1 -Cleanup -WhatIf -ScriptLanguage German
```

!!! warning "`-Cleanup` und `-RestoreSystem` fragen nicht nach"
    Sie legen sofort los, sieh dir also zuerst mit `-WhatIf` eine Vorschau an.

??? note "Liste der Optionen"
    | Option | Menü | Was sie macht |
    |---|---|---|
    | `-Steps` | 2 | Die empfohlene Einrichtung, Schritt für Schritt |
    | `-RecommendedExtras [all oder settings]` | 3 | Von HRY empfohlene Extras. `all` installiert alles, `settings` nur die Basiseinstellungen |
    | `-Cleanup` | 5 | Verschiebt unerwartete Dateien aus dem Spielordner |
    | `-Language [Name]` | 4 → 1 | Sprachen des Spiels auf jedem Zweig und wie man wechselt |
    | `-Plugins [Namen]` | 4 → 2 | Installiert oder aktualisiert Plugins, `rec` für die empfohlenen |
    | `-PluginConfig [Namen]` | 4 → 3 | Einstellungen von HRY für Plugins, `all` für alle installierten |
    | `-Renderer [Name]` | 4 → 4 | Installiert oder aktualisiert einen Renderer: `RB`, `SaiyansKing`, `kirides`, `fyryNy` oder `LegacyAltRenderer` |
    | `-RendererPlugins [Namen]` | 4 → 5 | Installiert GD3D11-RB mit optionalen Plugins: Namen, `all` oder `none` |
    | `-Tools [Namen]` | 4 → 6 | Installiert oder aktualisiert `GRawInput` oder `DXVK`. Eine Version kann dabeistehen: `DXVK-3`, `DXVK-2.7.1`, `DXVK-2.6.2` oder `DXVK-1.10.3` |
    | `-Uninstall <Namen>` | 4 → 7 | Entfernt Plugins, Werkzeuge oder den Renderer, `all` für alles |
    | `-GameDir <Pfad>` | 4 → 8 | Verwendet diesen Spielordner |
    | `-ScriptLanguage <Name>` | 4 → 9 | Sprache des Skripts: `German`, `English` oder `Polish` |
    | `-Compatibility` | 4 → 10 | Zeigt DEP und High DPI und bietet an, sie zu ändern |
    | `-RestoreSystem` | 4 → 11 | Stellt den Ordner `System` aus `system.zip` wieder her |
    | `-WhatIf` | | Vorschau anderer Optionen, ohne etwas zu ändern |
    | `-Ignore <Pfade>` | | Dateien, die unangetastet bleiben, z. B. `'Data\Plugins\zUtilities.vdf'`. `*` passt auf alles |
    | `-UnpackTo <Pfad>` | | Mit `-Renderer`: entpackt den Renderer nur in diesen Ordner |
    | `-Help` | | Alle Optionen mit Beispielen, auf Englisch |

    Trenne mehrere Namen oder Pfade mit Kommas. Ohne Namen zeigen Optionen mit `[ ]` eine Liste und fragen nach.

## Klappt es immer noch nicht?

Bitte um Hilfe und füge das Protokoll bei, `ArcholosTroubleshooting.log`. Um es zu finden, gib `%LOCALAPPDATA%\ArcholosTroubleshooting` in die
Adressleiste eines Ordnerfensters ein. Wenn du das Skript heruntergeladen hast, liegt es daneben. Es ist immer auf Englisch, damit andere es
lesen können. Sieh es vorher durch, denn die Ordnerpfade können deinen Windows-Benutzernamen enthalten.

Du kannst auch in die [Technische FAQ](technical_faq.md) schauen oder deine eigene [Konfiguration](custom_config.md) erstellen.

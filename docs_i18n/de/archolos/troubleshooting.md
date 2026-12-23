# Fehlerbehebung

Archolos startet nicht, stürzt ab oder sieht falsch aus? Dieses Skript prüft dein Spiel **von Steam oder GOG** und hilft dir, es zu reparieren.
Es kann auch Plugins, einen DirectX-11-Renderer und GRawInput für die Maus installieren.

!!! info "Fan-Tool"
    Gemacht von HRY, einem Fan, nicht von den Spielautoren. Am Spiel ändert sich nichts, bis du es im Menü auswählst,
    und keine Spieldatei wird gelöscht: Alles, was verschoben oder ersetzt wird, landet in einem [Sicherungsordner](#anderungen-ruckgangig-machen).

## Skript starten

1. Schließe das Spiel.
2. Drücke ++win+r++, gib `powershell` ein und drücke ++enter++.
3. Kopiere diesen Befehl, füge ihn mit ++ctrl+v++ in das blaue oder schwarze Fenster ein und drücke ++enter++:

    ```powershell
    irm https://made-by-hry.github.io/Gothic-Stash/assets/sources/archolos_troubleshooting/ArcholosTroubleshooting.ps1 | iex
    ```

4. Wähle die Sprache des Skripts: Deutsch, Englisch oder Polnisch. Enter nimmt die vorgeschlagene.

Das Skript findet das Spiel, prüft seine Dateien und zeigt dieses Menü. Gib eine Nummer ein und drücke ++enter++:

```
Was möchtest du tun?
  1. Spieldateien prüfen
  2. Empfohlene Einrichtung der Spielautoren, Schritt für Schritt
  3. Von HRY empfohlene Extras: Plugins, DirectX-11-Renderer und Einstellungen
  4. Weitere Optionen: Sprachen, andere Plugins, Deinstallation
  5. Unerwartete Dateien aus dem Spielordner verschieben
```

Punkt 5 gibt es nur, wenn die Prüfung unerwartete Dateien gefunden hat.

??? question "Das Skript startet nicht oder findet das Spiel nicht"
    | Problem | Lösung |
    |---|---|
    | Es meldet, dass es Windows PowerShell 5.1 braucht | Du bist in PowerShell 7. Öffne **Windows PowerShell** über das Startmenü |
    | „Die Ausführung von Skripts ist auf diesem System deaktiviert“ | Das betrifft nur eine heruntergeladene Datei. Nutze den Befehl oben oder siehe den nächsten Kasten |
    | Smart App Control blockiert es | Entscheide zuerst über [Schritt 4 der empfohlenen Einrichtung](#empfohlene-einrichtung) |
    | Es kann etwas nicht herunterladen | Prüfe deine Internetverbindung und ob eine Firewall PowerShell blockiert |
    | Es findet das Spiel nicht oder das falsche | Wähle 4, dann 7 und gib den vollständigen Pfad des Spielordners ein |

??? note "Aus einer heruntergeladenen Datei starten"
    1. Öffne den Spielordner. Steam: Rechtsklick auf das Spiel > Verwalten > Lokale Dateien durchsuchen.
       GOG Galaxy: Schaltfläche neben Spielen > Installation verwalten > Ordner anzeigen.
    2. Speichere dort [ArcholosTroubleshooting.ps1](../assets/sources/archolos_troubleshooting/ArcholosTroubleshooting.ps1).
       Alles andere, was das Skript braucht, lädt es von dieser Seite.
    3. Klicke in die Adressleiste des Ordnerfensters, gib `powershell` ein und drücke ++enter++.
    4. Erlaube Skripte nur für dieses Fenster und starte dann das Skript:

    ```powershell
    Set-ExecutionPolicy -Scope Process Bypass -Force
    .\ArcholosTroubleshooting.ps1
    ```

## Was du auswählst

**4 → 2** bedeutet: Wähle 4 im Menü und dann 2 im nächsten.

| Dein Problem oder Ziel | Auswahl | Details |
|---|---|---|
| Das Spiel startet nicht oder stürzt ab | **2** | [Empfohlene Einrichtung](#empfohlene-einrichtung) |
| Vielleicht fehlen Dateien, oder von Mods ist etwas übrig | **1** | [Spieldateien prüfen](#spieldateien-prufen) |
| Deine Einstellungen sind kaputt | **3 → 5** | [Basiseinstellungen](#basiseinstellungen) |
| Du willst alles, was HRY empfiehlt | **3** | [Empfohlene Extras](#empfohlene-extras) |
| Du willst bessere Grafik, oder dein Renderer macht Probleme | **4 → 4** | [DirectX-11-Renderer](#directx-11-renderer) |
| Die Maus lässt sich schwer steuern, oder Alt+Tab macht Probleme | **4 → 2** | [GRawInput](#plugins-und-grawinput) |
| Du willst Plugins hinzufügen oder aktualisieren | **4 → 2** | [Plugins und GRawInput](#plugins-und-grawinput) |
| Du willst in einer anderen Sprache spielen | **4 → 1** | [Sprachen des Spiels](#sprachen-des-spiels) |
| Du willst entfernen, was das Skript installiert hat | **4 → 6** | [Änderungen rückgängig machen](#anderungen-ruckgangig-machen) |

## Empfohlene Einrichtung

**Menü: 2.** Darum bitten die Spielautoren. Das Skript zeigt, was es auf deinem PC findet, und bietet bei jedem Schritt Hilfe an.
Enter überspringt einen Schritt.

1. **Installiere das Spiel vollständig neu.** Kopiere vorher deine Spielstände an einen anderen Ort. Um den großen Download zu
   vermeiden, kann das Skript stattdessen unerwartete Dateien verschieben, und Steam oder GOG Galaxy repariert den Rest nach Schritt 3.
2. **Füge Union nicht selbst hinzu.** Version 2.0 des Spiels enthält es bereits.
3. **Füge das Spiel zu den Ausschlüssen von Windows Defender hinzu.** Du wählst zwischen dem ganzen Spielordner, wie von den
   Autoren gewünscht, und nur den Programmdateien des Spiels. Das zweite ist sicherer, weil alles andere weiterhin geprüft wird.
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
- Die Prüfung vergleicht nur Namen. Eine beschädigte Datei mit dem richtigen Namen bemerkt sie nicht.

Bei der Steam-Version bietet das Skript auch an, den sauberen Ordner `System` als `system.zip` zu sichern. Sag Ja, außer du glaubst,
dass Dateien darin geändert wurden. Wenn später eine Mod etwas kaputt macht, stellt **4 → 9** den Ordner wieder her.

## Empfohlene Extras

**Menü: 3.** Das empfiehlt HRY zum Spielen. Alles wurde mit Archolos getestet, ist aber nicht von den Spielautoren.
Bring das Spiel zuerst ohne Extras zum Laufen, damit du weißt, woher ein späteres Problem kommt.

| Extra | Was es macht |
|---|---|
| `Union_MarvinHelper` | Erweitert die Konsole und den Marvin-Modus |
| `Union_QuickLoot` | Plündert, ohne das Inventar zu öffnen |
| `zUtilities` | Viele Spieloptionen, im Spielmenü einstellbar |
| `GRawInput` | Nimmt Maus- und Tastatureingaben direkt von Windows |
| `GD3D11-RB` | DirectX-11-Renderer |
| Basiseinstellungen | Ersetzen deine Einstellungen durch einen sicheren Ausgangspunkt |

Dann wählst du aus, was du möchtest:

```
  1. Alles: Plugins, Renderer und Basiseinstellungen
  2. Plugins und Renderer, ohne die Basiseinstellungen
  3. Nur die Plugins
  4. Nur den Renderer
  5. Nur die Basiseinstellungen
```

GRawInput zählt hier als Plugin. Zum Aktualisieren wählst du später dasselbe noch einmal.

### Basiseinstellungen

**Menü: 3 → 5.** Das sind die Dateien, auf denen die Seite [Benutzerdefinierte Konfiguration](custom_config.md) aufbaut. Sie ersetzen
`Gothic.ini`, `SystemPack.ini` und, wenn du einen Renderer hast, dessen `UserSettings.ini`.

- **Alles, was du eingestellt hast, wird zurückgesetzt**, auch Tasten, Lautstärke und Plugins. Deine alten Dateien kommen in den
  [Sicherungsordner](#anderungen-ruckgangig-machen).
- Die Auflösung ist dann 1920x1080. Du kannst sie im Spiel ändern.
- Wenn du die Einstellungen selbst wählen willst, nutze stattdessen die [Benutzerdefinierte Konfiguration](custom_config.md).

## DirectX-11-Renderer

**Menü: 4 → 4.** Renderer laufen nicht auf jedem PC gleich gut. Wenn einer Probleme macht, probiere einen anderen:

| Renderer | Info |
|---|---|
| [`GD3D11-RB`](https://github.com/Rebrond/GD3D11-RB/releases) | **Empfohlen von HRY**, mit Archolos getestet. Von Rebrond. Laut Autor haben KI-Werkzeuge bei den Änderungen geholfen |
| [`GD3D11-SaiyansKing`](https://github.com/SaiyansKing/GD3D11/releases) | Von SaiyansKing. GD3D11-RB basiert darauf |
| [`GD3D11-kirides`](https://github.com/kirides/GD3D11/releases) | Von kirides. Umgeht einen [Absturz beim Speichern](https://github.com/kirides/GD3D11/issues/614) in Archolos 2.0 |
| [`GD3D11-fyryNy`](https://github.com/fyryNy/GD3D11/releases) | Von fyryNy |

Die letzten drei hat HRY nicht getestet.

- Es kann nur ein Renderer installiert sein. Deine Auswahl ersetzt den alten, aber erst nach dem Herunterladen und Prüfen.
- Du bekommst immer die neueste Version, auch wenn es eine Testversion ist. Zum Aktualisieren wählst du denselben noch einmal.
- Wenn die Grafik nach einer Änderung nicht stimmt, lösche `System\GD3D11\UserSettings.ini`.
- GD3D11-RB hat optionale Plugins. Mit **4 → 5** wählst du sie aus.

## Plugins und GRawInput

**Menü: 4 → 2.** Zeigt eine Liste zum Auswählen: Union-Plugins von [sefaris.eu](https://sefaris.eu/union/plugins) und
[GRawInput](https://github.com/SaiyansKing/GRawInput/releases) von GitHub. Antworte mit Nummern oder Namen oder mit `rec` für alle
empfohlenen. Zum Aktualisieren installierst du ein Plugin noch einmal.

- **GRawInput** hilft bei schnellen Mäusen, Alt+Tab und Overlays. Wenn die Maus damit zu schnell oder zu langsam ist,
  ändere `SpeedMultiplierX` und `SpeedMultiplierY` in `System\GRawInput.ini`.
- **Einstellungen von HRY** für zUtilities, Union_QuickLoot, Union_MarvinHelper und zGamePad sind optional: **4 → 3** trägt sie in `Gothic.ini` ein.

!!! warning "Plugins führen im Spiel eigenen Code aus"
    Das Skript prüft, woher ein Download kommt. Es kann nicht sagen, ob ein Plugin sicher ist oder mit Archolos funktioniert.
    Getestet wurden nur die empfohlenen.

## Sprachen des Spiels

**Menü: 4 → 1.** Nicht jede Sprache gibt es auf jedem Steam-Zweig (Branch). Das Skript zeigt den aktuellen Stand und die Schritte zum Wechseln.
Stand 22. Dezember 2026:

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

Plugins, Renderer und Einstellungen funktionieren wie bei Steam. Das ist anders:

- **Für die Prüfung braucht das Skript eine Dateiliste von GOG.** Sie ist kleiner als 1 MB, und das Skript fragt vor dem Download.
- **GOG hat nicht für jede Version eine Liste.** Das Skript nimmt dann die der neuesten Version. Es zeigt dir nur die
  Unterschiede und verschiebt keine Dateien.
- Das Skript kann GOG Galaxy nicht öffnen, sagt dir aber, wo du klicken musst.
- Es kann die Spieldateien nicht mit den Originalen vergleichen und bietet keine `system.zip` an.
- Wenn du beide Versionen hast, nimmt das Skript die von Steam. Für die andere wählst du **4 → 7**.

Die GOG-Unterstützung wurde mit der echten Dateiliste von GOG getestet, aber noch nicht mit einer echten Installation.

## Änderungen rückgängig machen

**Plugins, GRawInput oder der Renderer:** **4 → 6** entfernt sie und stellt die ersetzten Dateien wieder her. Mach das zuerst.

**Alles andere** liegt in einem Sicherungsordner neben dem Spielordner, zum Beispiel `TheChroniclesOfMyrtana_removed\<Datum>`.
Kopiere den Inhalt dieser Ordner zurück in den Spielordner:

| Ordner | Was darin ist |
|---|---|
| `unexpected` | Dateien, die aus dem Spielordner verschoben wurden |
| `overwritten` | Deine alten Einstellungen und Dateien, die beim Wiederherstellen von `System` ersetzt wurden |
| `replaced` | Dateien, die ein Plugin oder Renderer ersetzt hat. **4 → 6** stellt sie wieder her |
| `uninstalled` | Dateien der Plugins und Renderer, die du entfernt hast |

**Ausschlüsse in Windows Defender:** Windows-Sicherheit > Viren- & Bedrohungsschutz > Einstellungen verwalten >
Ausschlüsse hinzufügen oder entfernen.

## Befehlszeilenoptionen

Mit dem Menü brauchst du sie nicht. Um dem Befehl Optionen hinzuzufügen, nutze diese Form. Dieses Beispiel zeigt auf Deutsch,
welche Dateien verschoben würden:

```powershell
& ([scriptblock]::Create((irm https://made-by-hry.github.io/Gothic-Stash/assets/sources/archolos_troubleshooting/ArcholosTroubleshooting.ps1))) -Cleanup -WhatIf -ScriptLanguage German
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
    | `-Plugins [Namen]` | 4 → 2 | Installiert oder aktualisiert Plugins und GRawInput, `rec` für die empfohlenen |
    | `-PluginConfig [Namen]` | 4 → 3 | Einstellungen von HRY für Plugins, `all` für alle installierten |
    | `-Renderer [Name]` | 4 → 4 | Installiert oder aktualisiert einen Renderer: `RB`, `SaiyansKing`, `kirides` oder `fyryNy` |
    | `-RendererPlugins [Namen]` | 4 → 5 | Installiert GD3D11-RB mit optionalen Plugins: Namen, `all` oder `none` |
    | `-Uninstall <Namen>` | 4 → 6 | Entfernt Plugins oder den Renderer, `all` für alles |
    | `-GameDir <Pfad>` | 4 → 7 | Verwendet diesen Spielordner |
    | `-ScriptLanguage <Name>` | 4 → 8 | Sprache des Skripts: `German`, `English` oder `Polish` |
    | `-RestoreSystem` | 4 → 9 | Stellt den Ordner `System` aus `system.zip` wieder her |
    | `-WhatIf` | | Vorschau anderer Optionen, ohne etwas zu ändern |
    | `-Ignore <Pfade>` | | Dateien, die unangetastet bleiben, z. B. `'Data\Plugins\zUtilities.vdf'`. `*` passt auf alles |
    | `-UnpackTo <Pfad>` | | Mit `-Renderer`: entpackt den Renderer nur in diesen Ordner |
    | `-Help` | | Alle Optionen mit Beispielen, auf Englisch |

    Trenne mehrere Namen oder Pfade mit Kommas. Ohne Namen zeigen Optionen mit `[ ]` eine Liste und fragen nach.

## Klappt es immer noch nicht?

Bitte um Hilfe und füge das Protokoll bei. Es ist immer auf Englisch, damit andere es lesen können:
`%LOCALAPPDATA%\ArcholosTroubleshooting\ArcholosTroubleshooting.log` oder neben dem Skript, wenn du es heruntergeladen hast.
Sieh es vorher durch, denn die Ordnerpfade können deinen Windows-Benutzernamen enthalten.

Du kannst auch in die [Technische FAQ](technical_faq.md) schauen oder deine eigene [Konfiguration](custom_config.md) erstellen.

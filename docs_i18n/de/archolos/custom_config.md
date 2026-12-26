---
render_macros: true
---

# Benutzerdefinierte Konfiguration

Du willst Archolos starten, ohne dich mit der [FAQ](technical_faq.md) durch Fehler zu kämpfen?  
Dann erstelle hier eine funktionierende, empfohlene Konfiguration, die höchstwahrscheinlich alle* deine Probleme löst.  
Die Konfiguration basiert auf dem [neuesten Release](https://github.com/Made-by-HRY/Gothic-Stash/releases/latest/).


## Anzeigeeinstellungen

Lege die Spielauflösung fest und wähle zwischen Fenstermodus und Vollbild.
Im Fenstermodus kann das Fenster auch auf deinem Bildschirm zentriert werden, gib dafür deine Bildschirmauflösung an.

{{ settings_table("resolution:text", "resolution:select", "startupWindowed") }}

{{ settings_details("centerWindow", "screenResolution:text", "screenResolution:select") }}


## Mauseinstellungen

Du nutzt eine neue Maus mit hoher Abtastrate (Polling-Rate) und hoher DPI? Dann sind die Standardeinstellungen der Maus nicht optimal.
Setze die `Mausempfindlichkeit` auf `3` und sieh selbst, wie viel besser es sich spielt. Außerdem kannst du das Standardsystem
mit [GRawInput](https://github.com/SaiyansKing/GRawInput/releases/latest) komplett umgehen.

{{ settings_table("mouseSensitivity", "mouseRotationScale", "mouseSmoothing") }}


## Oberfläche und Spielablauf

Spieloptionen, klicke auf das ⊕ neben einer Option, um zu sehen, was sie bewirkt.

{{ settings_table("invCatG1Mode", "playVideos", "showUnreadDocsIndicator", "showSummonUI", "showEnableVomit", "showFoodBonus", "itemHighlight") }}


## Sonstige Einstellungen

Weitere Einstellungen, die du vielleicht ändern möchtest.

{{ settings_table("fpsLimit", "fpsLimitDx11", "fpsLimitGame", "invMaxColumns", "showWeaponTrails", "hideFocus", "hideTakeAnimation") }}


## Union-Plugins

Das Spiel fügt die Konfigurationsabschnitte seiner Union-Plugins beim ersten Start in die `Gothic.ini` ein.
Wähle die Plugins aus, deren Abschnitt gleich mit den Standardwerten enthalten sein soll, um ihn vor dem Spielen anzupassen.
Ihre Texte (z. B. Meldungen beim Schnellspeichern) fügt weiterhin das Spiel hinzu, in der Sprache deiner Spielversion.

{{ settings_table("pluginZUtilities", "pluginQuickLoot", "pluginMarvinHelper", "pluginZGamepad", select_all=True) }}

Die Einstellungen eines ausgewählten Plugins erscheinen unten, mit den Standardwerten vorausgefüllt.
Felder mit Tasten verwenden die Tastennamen der Spiel-Engine, z. B. `KEY_F` oder `MOUSE_BUTTONRIGHT`, die vollständige Liste steht in
[zInput_Const.h](https://gitlab.com/union-framework/gothic-api/-/blob/main/ZenGin/Gothic_II_Addon/API/zInput_Const.h).

{{ plugin_fields_table("zUtilities") }}

{{ plugin_fields_table("quickLoot") }}

{{ plugin_fields_table("marvinHelper") }}

{{ plugin_fields_table("zGamepad") }}


## ZIP herunterladen

Wenn du alle Optionen nach deinen Wünschen eingestellt hast, klicke auf den Button für deine Spielversion.  
Bitte hab etwas Geduld, die Skripte müssen alle Eingaben verarbeiten und die empfohlenen Einstellungen anpassen,
das kann einen Moment dauern.

Deine Einstellungen sind in beiden ZIPs gleich. Die ZIP für Add-in/ModDB hat nur zusätzliche Unterordner in `ZENResources` für den DirectX-11-Renderer,
einen für jede Sprachversion. Die Steam/GOG-Version braucht sie nicht.

[Für Steam/GOG herunterladen](#zip-herunterladen){ .md-button .md-button--primary data-download="steamGog" }
[Für Add-in/ModDB herunterladen](#zip-herunterladen){ .md-button .md-button--primary data-download="addIn" }
{ .download-buttons }

{{ custom_config_scripts() }}

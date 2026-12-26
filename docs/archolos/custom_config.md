---
render_macros: true
---

# Custom Config

Want to launch Archolos without troubleshooting with the [FAQ](technical_faq.md)?   
Then use this site to generate a working recommended configuration that should most likely fix all* of your problems.  
The configuration will be based on the [latest release](https://github.com/Made-by-HRY/Gothic-Stash/releases/latest/).


## Display Settings

Set the game resolution and choose between window mode and fullscreen.
In window mode the window can also be centered on your screen, enter your screen resolution for that.

{{ settings_table("resolution:text", "resolution:select", "startupWindowed") }}

{{ settings_details("centerWindow", "screenResolution:text", "screenResolution:select") }}


## Mouse Settings

Using a new mouse with high polling rate and high DPI? Then the default mouse settings aren't optimal, 
set the `Mouse sensitivity` to `3` and see how much better it is. Apart from that you could try to bypass the default system 
altogether with [GRawInput](https://github.com/SaiyansKing/GRawInput/releases/latest).

{{ settings_table("mouseSensitivity", "mouseRotationScale", "mouseSmoothing") }}


## Interface and Gameplay

Game options, click the ⊕ next to an option to see what it does.

{{ settings_table("invCatG1Mode", "playVideos", "showUnreadDocsIndicator", "showSummonUI", "showEnableVomit", "showFoodBonus", "itemHighlight") }}


## Miscellaneous Settings

Some other settings that you might like to change.

{{ settings_table("fpsLimit", "fpsLimitDx11", "fpsLimitGame", "invMaxColumns", "showWeaponTrails", "hideFocus", "hideTakeAnimation") }}


## Union Plugins

The game adds the config sections of its Union plugins to the `Gothic.ini` on the first launch.
Select the plugins whose section should be included right away, with the default values, to edit them before playing.
Their texts (e.g. quick save messages) are still added by the game, in the language of your game version.

{{ settings_table("pluginZUtilities", "pluginQuickLoot", "pluginMarvinHelper", "pluginZGamepad", select_all=True) }}

The settings of a selected plugin appear below, prefilled with its defaults.
Key fields use the game engine's key names, e.g. `KEY_F` or `MOUSE_BUTTONRIGHT`, the full list is in
[zInput_Const.h](https://gitlab.com/union-framework/gothic-api/-/blob/main/ZenGin/Gothic_II_Addon/API/zInput_Const.h).

{{ plugin_fields_table("zUtilities") }}

{{ plugin_fields_table("quickLoot") }}

{{ plugin_fields_table("marvinHelper") }}

{{ plugin_fields_table("zGamepad") }}


## Download ZIP

After setting all the options to your preferences, click the button for your version of the game.  
Please be patient, the scripts have to process all of your inputs and modify the recommended settings,
so it might take some time.

Your settings are the same in both ZIPs. The one for Add-in/ModDB only has additional `ZENResources` subfolders for the DirectX 11 renderer,
one for each language version, which the Steam/GOG version doesn't need.

[Download for Steam/GOG](#download-zip){ .md-button .md-button--primary data-download="steamGog" }
[Download for Add-in/ModDB](#download-zip){ .md-button .md-button--primary data-download="addIn" }
{ .download-buttons }

{{ custom_config_scripts() }}

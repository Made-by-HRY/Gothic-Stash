---
render_macros: true
---

# Custom Config

Want to launch Archolos without troubleshooting with the [FAQ](technical_faq.md)?   
Then use this site to generate a working recommended configuration that should most likely fix all* of your problems.  
The configuration will be based on the [latest release](https://github.com/Made-by-HRY/Gothic-Stash/releases/latest/).


## Set Game Resolution

Only the last change matters, either enter it manually or select a resolution from the list.

{{ settings_table("resolution:text", "resolution:select") }}


## Center Window

Maybe you want to play in a window, centered on your screen? To do that, provide your screen resolution below. 
Based on that both the `WindowPosX` and `WindowPosY` in the `SystemPack.ini` will be calculated.

{{ settings_table("screenResolution") }}


## Mouse Settings

Using a new mouse with high pooling rate and high DPI? Then the default mouse settings aren't optimal, 
set the `Mouse sensitivity` to `3` and see how much better it is. Apart from that you could try to bypass the default system 
altogether with [GRawInput](https://github.com/SaiyansKing/GRawInput/releases/latest).

{{ settings_table("mouseSensitivity", "mouseRotationScale", "mouseSmoothing") }}


## Gamepad Settings

Want to play with a gamepad? The support is disabled by default, enable it here.
These settings are saved in the `[ZGAMEPAD]` section of the `Gothic.ini`.

{{ settings_table("gamepadEnabled", "gamepadVibration", "gamepadHintsIconScale") }}


## Interface and Gameplay

Game options, hover over the number next to an option to see what it does.

{{ settings_table("invCatG1Mode", "playVideos", "showUnreadDocsIndicator", "showSummonUI", "showEnableVomit", "showFoodBonus") }}


## Miscellaneous Settings

Some other settings that you might like to change.

{{ settings_table("fpsLimit", "invMaxColumns", "showWeaponTrails", "hideFocus", "hideTakeAnimation") }}


## Union Plugins

The game adds the config sections of its Union plugins to the `Gothic.ini` on the first launch.
Select the plugins whose section should be included right away, with the default values, to edit them before playing.
Their texts (e.g. quick save messages) are still added by the game, in the language of your game version.

{{ settings_table("pluginZUtilities", "pluginQuickLoot", "pluginMarvinHelper") }}

The settings of a selected plugin appear below, prefilled with its defaults.

{{ plugin_fields_table("zUtilities") }}

{{ plugin_fields_table("quickLoot") }}

{{ plugin_fields_table("marvinHelper") }}


## Download ZIP

After setting all the options to your preferences click the button below.  
Please be patient the scripts have to process all of your inputs and modify the recommended settings, 
so it might take some time.

[Download Custom Configuration With All The Settings Set Above](#download-zip){ .md-button .md-button--primary #download-zip-button }  

{{ custom_config_scripts() }}

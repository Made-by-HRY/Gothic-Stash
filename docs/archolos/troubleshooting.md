# Troubleshooting

Archolos doesn't start, crashes or looks wrong? This script checks your game, **from Steam or GOG**, and helps you to fix it.
It can also install plugins, a DirectX 11 renderer and GRawInput for the mouse.

!!! info "Fan-made tool"
    Made by HRY, a fan, not by the game's authors. Nothing in the game changes until you choose it in the menu,
    and no game file is ever deleted: whatever is moved or replaced goes to a [backup folder](#undo-changes).

## Start the Script

1. Close the game.
2. Press ++win+r++, type `powershell` and press ++enter++.
3. Copy this command, paste it into the blue or black window with ++ctrl+v++ and press ++enter++:

    ```powershell
    irm https://made-by-hry.github.io/Gothic-Stash/assets/sources/archolos_troubleshooting/ArcholosTroubleshooting.ps1 | iex
    ```

4. Pick the language of the script: English, Polish or German. Enter takes the suggested one.

The script finds the game, checks its files and shows this menu. Type a number and press ++enter++:

```
What do you want to do?
  1. Check the game files
  2. Recommended setup from the game's authors, step by step
  3. HRY's recommended extras: plugins, DirectX 11 renderer and settings
  4. More options: languages, other plugins, uninstall
  5. Move unexpected files out of the game folder
```

Item 5 is only there if the check found unexpected files.

??? question "The script doesn't start or doesn't find the game"
    | Problem | Solution |
    |---|---|
    | It says that it needs Windows PowerShell 5.1 | You are in PowerShell 7. Open **Windows PowerShell** from the Start menu |
    | "Running scripts is disabled on this system" | This only affects a downloaded file. Use the command above, or see the next box |
    | Smart App Control blocks it | Decide about [step 4 of the recommended setup](#recommended-setup) first |
    | It can't download something | Check your connection, and whether a firewall blocks PowerShell |
    | It doesn't find the game, or finds the wrong one | Choose 4, then 7, and enter the full path of the game folder |

??? note "Run it from a downloaded file instead"
    1. Open the game folder. Steam: right-click the game > Manage > Browse local files.
       GOG Galaxy: button next to Play > Manage installation > Show folder.
    2. Save [ArcholosTroubleshooting.ps1](../assets/sources/archolos_troubleshooting/ArcholosTroubleshooting.ps1) there.
       It loads everything else that it needs from this site.
    3. Click the address bar of the folder window, type `powershell` and press ++enter++.
    4. Allow scripts for this window only, then start the script:

    ```powershell
    Set-ExecutionPolicy -Scope Process Bypass -Force
    .\ArcholosTroubleshooting.ps1
    ```

## What to Choose

**4 → 2** means: choose 4 in the menu, then 2 in the next one.

| Your problem or goal | Choose | Details |
|---|---|---|
| The game doesn't start or crashes | **2** | [Recommended Setup](#recommended-setup) |
| Files may be missing, or left over from mods | **1** | [Check the Game Files](#check-the-game-files) |
| Your settings are broken | **3 → 5** | [Base settings](#base-settings) |
| You want everything that HRY recommends | **3** | [Recommended Extras](#recommended-extras) |
| You want better graphics, or your renderer causes problems | **4 → 4** | [DirectX 11 Renderers](#directx-11-renderers) |
| The mouse is hard to control, or Alt+Tab causes problems | **4 → 2** | [GRawInput](#plugins-and-grawinput) |
| You want to add or update plugins | **4 → 2** | [Plugins and GRawInput](#plugins-and-grawinput) |
| You want to play in another language | **4 → 1** | [Languages of the Game](#languages-of-the-game) |
| You want to remove what the script installed | **4 → 6** | [Undo Changes](#undo-changes) |

## Recommended Setup

**Menu: 2.** This is what the game's authors ask for. The script shows what it finds on your PC and offers help with each step.
Enter skips a step.

1. **Reinstall the game completely.** Copy your saves to another place first. To avoid the big download, the script can move
   unexpected files out instead, and Steam or GOG Galaxy then repairs the rest after step 3.
2. **Don't add Union yourself.** Version 2.0 of the game already includes it.
3. **Add the game to the exclusions of Windows Defender.** You choose between the whole game folder, as the authors ask,
   and only the game's program files. The second one is safer, because everything else is still checked.
4. **Turn off Smart App Control:** Windows Security > App & browser control > Smart App Control settings > Off.
   The script only opens the page.
5. **Reinstall the Visual C++ libraries** with the
   [All-in-One package](https://github.com/abbodi1406/vcredist/releases/tag/v0.107.0). It's made by abbodi1406, not by Microsoft.
6. **Make sure that the game has your language.** See [Languages of the Game](#languages-of-the-game).

!!! tip "Try the game after step 3"
    For some players, the exclusion was enough. The script asks whether the game works now, and stops if it does.

!!! warning "Steps 4 and 5 change the whole PC"
    You may not be able to turn Smart App Control on again without resetting Windows.

Steps 3 and 5 need admin rights. Windows asks you for them, so don't start the script as administrator.

## Check the Game Files

**Menu: 1.** The script also does this each time it starts.

| Report | Meaning | What to do |
|---|---|---|
| `MISSING` | The game should have this file | Let Steam or GOG Galaxy repair the game, see below |
| `UNEXPECTED` | Not part of the game: a mod or a leftover | Nothing if the game works. Otherwise menu item 5 |

- **Repair in Steam:** right-click the game > Properties > Installed Files > Verify integrity of game files.
- **Repair in GOG Galaxy:** button next to Play > Manage installation > Verify / Repair.
- **Item 5 also moves mods that you added yourself.** Saves, and extras that this script installed, stay.
- "Created by the game" counts logs and similar files. They are normal.
- The check only compares names. It doesn't notice a damaged file with the right name.

With the Steam version, the script also offers to save the clean `System` folder as `system.zip`. Say yes, unless you think that files
in it were changed. If a mod breaks something later, **4 → 9** restores the folder.

## Recommended Extras

**Menu: 3.** This is what HRY recommends for playing. All of it was tested with Archolos, but it isn't from the game's authors.
Get the game running without it first, so that you know where a later problem comes from.

| Extra | What it does |
|---|---|
| `Union_MarvinHelper` | Extends the console and Marvin mode |
| `Union_QuickLoot` | Loots without opening the inventory |
| `zUtilities` | Many gameplay options, set in the game menu |
| `GRawInput` | Takes mouse and keyboard input directly from Windows |
| `GD3D11-RB` | DirectX 11 renderer |
| Base settings | Replaces your settings with a safe starting point |

You then choose what you want:

```
  1. Everything: plugins, renderer and base settings
  2. Plugins and renderer, without the base settings
  3. Only the plugins
  4. Only the renderer
  5. Only the base settings
```

GRawInput counts as a plugin here. Choose the same again later to update.

### Base Settings

**Menu: 3 → 5.** These are the files that the [Custom Config](custom_config.md) page starts from. They replace `Gothic.ini`,
`SystemPack.ini` and, if you have a renderer, its `UserSettings.ini`.

- **Everything you have set is reset**, also keys, volume and plugins. Your old files go to the [backup folder](#undo-changes).
- The resolution is then 1920x1080. Change it in the game.
- To choose the settings yourself, use the [Custom Config](custom_config.md) page instead.

## DirectX 11 Renderers

**Menu: 4 → 4.** Renderers don't work the same on every PC. If one causes problems, try another one:

| Renderer | About it |
|---|---|
| [`GD3D11-RB`](https://github.com/Rebrond/GD3D11-RB/releases) | **Recommended by HRY**, tested with Archolos. By Rebrond, who says that AI tools helped to make the changes |
| [`GD3D11-SaiyansKing`](https://github.com/SaiyansKing/GD3D11/releases) | By SaiyansKing. GD3D11-RB is based on it |
| [`GD3D11-kirides`](https://github.com/kirides/GD3D11/releases) | By kirides. Has a workaround for a [crash when saving](https://github.com/kirides/GD3D11/issues/614) in Archolos 2.0 |
| [`GD3D11-fyryNy`](https://github.com/fyryNy/GD3D11/releases) | By fyryNy |

HRY hasn't tested the last three.

- Only one renderer can be installed. Your choice replaces the old one, but only after it was downloaded and checked.
- You always get the newest release, also if it's a test version. Choose the same one again to update it.
- If the graphics look wrong after a change, delete `System\GD3D11\UserSettings.ini`.
- GD3D11-RB has optional plugins. **4 → 5** lets you choose from them.

## Plugins and GRawInput

**Menu: 4 → 2.** Shows a list to pick from: Union plugins from [sefaris.eu](https://sefaris.eu/union/plugins) and
[GRawInput](https://github.com/SaiyansKing/GRawInput/releases) from GitHub. Answer with numbers or names, or with `rec` for all
recommended ones. Install a plugin again to update it.

- **GRawInput** helps with fast mice, Alt+Tab and overlays. If the mouse is too fast or too slow with it,
  change `SpeedMultiplierX` and `SpeedMultiplierY` in `System\GRawInput.ini`.
- **HRY's settings** for zUtilities, Union_QuickLoot, Union_MarvinHelper and zGamePad are optional: **4 → 3** puts them into `Gothic.ini`.

!!! warning "Plugins run their own code inside the game"
    The script checks where a download comes from. It can't tell whether a plugin is safe or works with Archolos.
    Only the recommended ones were tested.

## Languages of the Game

**Menu: 4 → 1.** Not every language is on every Steam branch. The script shows the current state and the steps to switch.
As of 22 December 2026:

| Language | Where to play it on Steam |
|---|---|
| Polish, English, German, Czech, Hungarian | Base branch |
| Spanish, Italian, Russian, Ukrainian | `crowdin` branch |
| Latin American Spanish | `v1.2.11` branch, the old version without the 2.0 update |
| French | Not available |

- **Change the branch in Steam:** right-click the game > Properties > Game Versions & Betas. Back up your saves first,
  because a save may not work in another version.
- **Change the language in Steam:** Properties > General.
- **GOG** has the five languages of the first row: button next to Play > Manage installation > Configure > Language.

## GOG Version

Plugins, renderers and settings work the same as with Steam. These things are different:

- **For the check, the script needs a list of files from GOG.** It's less than 1 MB, and the script asks before it downloads it.
- **GOG doesn't have a list for every version.** The script then uses the one for the newest version. It only shows you the
  differences and moves no files.
- The script can't open GOG Galaxy, but it tells you where to click.
- It can't compare the game's files with the originals, and it doesn't offer to make a `system.zip`.
- If you have both versions, the script takes the one from Steam. For the other one, choose **4 → 7**.

The GOG support was tested with GOG's real file list, but not with a real installation yet.

## Undo Changes

**Plugins, GRawInput or the renderer:** **4 → 6** removes them and puts back the files they replaced. Do this first.

**Everything else** is in a backup folder next to the game folder, for example `TheChroniclesOfMyrtana_removed\<date>`.
Copy what is inside these folders back into the game folder:

| Folder | What is in it |
|---|---|
| `unexpected` | Files that were moved out of the game folder |
| `overwritten` | Your old settings, and files replaced by restoring `System` |
| `replaced` | Files replaced by a plugin or renderer. **4 → 6** puts these back |
| `uninstalled` | Files of the plugins and renderers that you removed |

**Windows Defender exclusions:** Windows Security > Virus & threat protection > Manage settings > Add or remove exclusions.

## Command-Line Options

You don't need these if you use the menu. To add options to the command, use this form. This one previews in German which files
would be moved:

```powershell
& ([scriptblock]::Create((irm https://made-by-hry.github.io/Gothic-Stash/assets/sources/archolos_troubleshooting/ArcholosTroubleshooting.ps1))) -Cleanup -WhatIf -ScriptLanguage German
```

!!! warning "`-Cleanup` and `-RestoreSystem` don't ask"
    They start right away, so preview them with `-WhatIf` first.

??? note "List of options"
    | Option | Menu | What it does |
    |---|---|---|
    | `-Steps` | 2 | The recommended setup, step by step |
    | `-RecommendedExtras [all or settings]` | 3 | HRY's recommended extras. `all` installs everything, `settings` only the base settings |
    | `-Cleanup` | 5 | Moves unexpected files out of the game folder |
    | `-Language [name]` | 4 → 1 | Languages of the game on each branch, and how to switch |
    | `-Plugins [names]` | 4 → 2 | Installs or updates plugins and GRawInput, `rec` for the recommended ones |
    | `-PluginConfig [names]` | 4 → 3 | HRY's settings for plugins, `all` for all installed ones |
    | `-Renderer [name]` | 4 → 4 | Installs or updates a renderer: `RB`, `SaiyansKing`, `kirides` or `fyryNy` |
    | `-RendererPlugins [names]` | 4 → 5 | Installs GD3D11-RB with optional plugins: names, `all` or `none` |
    | `-Uninstall <names>` | 4 → 6 | Removes plugins or the renderer, `all` for everything |
    | `-GameDir <path>` | 4 → 7 | Uses this game folder |
    | `-ScriptLanguage <name>` | 4 → 8 | Language of the script: `English`, `Polish` or `German` |
    | `-RestoreSystem` | 4 → 9 | Restores the `System` folder from `system.zip` |
    | `-WhatIf` | | Previews other options without changing anything |
    | `-Ignore <paths>` | | Files to leave alone, e.g. `'Data\Plugins\zUtilities.vdf'`. `*` matches anything |
    | `-UnpackTo <path>` | | With `-Renderer`: only unpacks the renderer into this folder |
    | `-Help` | | All options with examples, in English |

    Separate several names or paths with commas. Without a name, options in `[ ]` show a list and ask.

## Still Stuck?

Ask for help and add the log. It's always in English, so that others can read it:
`%LOCALAPPDATA%\ArcholosTroubleshooting\ArcholosTroubleshooting.log`, or next to the script if you downloaded it.
Look through it first, because its folder paths can include your Windows user name.

You can also try the [Technical FAQ](technical_faq.md) or create your own [Custom Config](custom_config.md).

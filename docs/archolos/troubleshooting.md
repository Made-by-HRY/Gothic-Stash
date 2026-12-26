# Troubleshooting

Archolos doesn't start, crashes or looks wrong? This script checks your game, **from Steam or GOG**, and helps you to fix it.
It can also install plugins, renderers and tools for better graphics and controls.

!!! info "Fan-made tool"
    Made by HRY, a fan, not by the game's authors. Nothing in the game changes until you choose it in the menu,
    and no game file is ever deleted: whatever is moved or replaced goes to a [backup folder](#undo-changes).

## Start the Script

Close the game first. Then use one of these two ways. Both start the same script.

### With One Command (Recommended)

There is nothing to download by hand, and you always get the newest version.

1. Press ++win+r++, type `powershell` and press ++enter++.
2. Copy this command, paste it into the new window with ++ctrl+v++ and press ++enter++:

    ``` { .powershell .wrap }
    irm https://made-by-hry.github.io/Gothic-Stash/assets/sources/archolos_troubleshooting/ArcholosTroubleshooting.ps1 | iex
    ```

!!! warning "Does uBlock Origin block the copy button?"
    It then warns about a "ClickFix attack" and copies nothing. ClickFix is a scam: a website gets people to paste a command that
    installs malware. The command above has the same form, because it loads a script from the internet and runs it right away.
    uBlock Origin can't tell whether that script is good or bad.

    So only run a command like this if you trust the site that it's from:

    - **You trust this site:** select the command with the mouse and copy it with ++ctrl+c++.
    - **You aren't sure:** [download the script](#with-a-downloaded-file) and look into the file before you start it.

### With a Downloaded File

This way you can read the script first, or keep it.

1. Download the script, for example to your Downloads folder:

    [ArcholosTroubleshooting.ps1](../assets/sources/archolos_troubleshooting/ArcholosTroubleshooting.ps1){ .md-button download="ArcholosTroubleshooting.ps1" }

2. Open the folder with the file. Click the address bar of the folder window, type `powershell` and press ++enter++.
3. Copy these two lines, paste them into the new window with ++ctrl+v++ and press ++enter++.
   The first line allows scripts, but only in this window:

    ```powershell
    Set-ExecutionPolicy -Scope Process Bypass -Force
    .\ArcholosTroubleshooting.ps1
    ```

### If It Doesn't Start

| Problem | Solution |
|---|---|
| Something else is pasted, not the command | uBlock Origin has blocked the copy button, [see above](#with-one-command-recommended) |
| It says that it needs Windows PowerShell 5.1 | You are in PowerShell 7. Press ++win+r++, type `powershell` and start the script there |
| "Running scripts is disabled on this system" | This only affects the downloaded file. Run both lines from step 3 in the same window |
| An old version starts | Delete the old file before you download the script again |
| Smart App Control blocks it | Decide about [step 4 of the recommended setup](#recommended-setup) first |
| It can't download something | Check your connection, and whether a firewall blocks PowerShell |

## What to Choose

The script first asks for its own language: English, Polish or German. Enter takes the suggested one.
Then it finds the game, checks its files and shows this menu. Type a number and press ++enter++:

```
What do you want to do?
  1. Check the game files
  2. Recommended setup from the game's authors, step by step
  3. HRY's recommended extras: plugins, DirectX 11 renderer and settings
  4. More options: languages, other plugins, tools, uninstall
  5. Move unexpected files out of the game folder
```

Item 5 is only there if the check found unexpected files. On this page, **4 → 2** means: choose 4 in the menu, then 2 in the next one.

| Your problem or goal | Choose | Details |
|---|---|---|
| The game doesn't start or crashes | **2** | [Recommended Setup](#recommended-setup) |
| The game stops with "Access Violation" | **2**, then **4 → 10** | [DEP and High DPI](#dep-and-high-dpi) |
| The game can't find `GOTHIC.DAT` | **4 → 1** | [Languages of the Game](#languages-of-the-game) |
| The picture is blurry or too big for the screen | **4 → 10** | [DEP and High DPI](#dep-and-high-dpi) |
| The resolution or other settings don't stay | **1** | [Settings That Don't Stay](#settings-that-dont-stay) |
| Your settings are broken | **3 → 6** | [Base Settings](#base-settings) |
| Files may be missing, or left over from mods | **1** | [Check the Game Files](#check-the-game-files) |
| The mouse is hard to control, or Alt+Tab causes problems | **4 → 6** | [GRawInput](#grawinput) |
| You want better graphics, or your renderer causes problems | **4 → 4** | [Renderers](#renderers) |
| You have a DirectX 11 renderer and an AMD graphics card | **4 → 6** | [DXVK](#dxvk) |
| You want everything that HRY recommends | **3** | [Recommended Extras](#recommended-extras) |
| You want to add or update plugins | **4 → 2** | [Plugins](#plugins) |
| You want to play in another language | **4 → 1** | [Languages of the Game](#languages-of-the-game) |
| You want to remove what the script installed | **4 → 7** | [Undo Changes](#undo-changes) |
| The script doesn't find the game, or finds the wrong one | **4 → 8** | Enter the full path of the game folder |

## Recommended Setup

**Menu: 2.** This is what the game's authors ask for. The script shows what it finds on your PC and offers help with each step.
Enter skips a step.

1. **Reinstall the game completely.** Copy your saves to another place first. To avoid the big download, the script can move
   unexpected files out instead, and Steam or GOG Galaxy then repairs the rest after step 3.
2. **Don't add Union yourself.** Version 2.0 of the game already includes it.
3. **Add the game to the exclusions of Windows Defender.** You choose what it no longer checks or blocks:
   the whole game folder, as the authors ask, or only the game's program files. The second one is safer,
   because plugins and renderers that you add later are still checked.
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
- The check compares names, so it doesn't notice a damaged file with the right name. Only with the Steam version,
  it also names program files in `System` that were replaced.

**Backup of the `System` folder (Steam only):** if nothing is missing or replaced, item 1 offers to save the clean folder as
`system.zip`. Say yes, unless you think that files in it were changed. If a mod breaks something later, **4 → 11** restores it.

### Settings That Don't Stay

You change the resolution, and at the next start the old one is back? Then the game may not be able to save its settings.
The check says so if it finds one of these for `Gothic.ini`, `SystemPack.ini` or the renderer's `UserSettings.ini`:

| Report | What to do |
|---|---|
| Read-only | The script asks whether to turn it off. Say yes, unless you set it yourself to protect your settings |
| No write access | Right-click the game folder > Properties > Security > Edit > Users > Modify > Allow |

Don't start the script as administrator for this, or it may have write access where the game has none.

## DEP and High DPI

**Menu: 4 → 10.** Two settings of Windows for `Gothic2.exe`. They aren't part of the authors' setup, and most players don't need
them. The script shows both and only offers what makes a difference on your PC.

| Setting | When it matters | What the script can do |
|---|---|---|
| DEP, a memory protection | The game stops with "Access Violation" | Turn it off for the game, or show you where to do that in Windows. Only do it if the game crashes, because it is then less protected |
| High DPI | The picture is blurry or too big for the screen | Stop Windows from enlarging the game |

Choose the same again to undo it. If you move the game folder, you have to set it again.

## Recommended Extras

**Menu: 3.** This is what HRY recommends for playing. All of it was tested with Archolos, but it isn't from the game's authors.
Get the game running without it first, so that you know where a later problem comes from.

| Extra | What it does |
|---|---|
| `Union_MarvinHelper` | Extends the console and Marvin mode |
| `Union_QuickLoot` | Loots without opening the inventory |
| `zUtilities` | Many gameplay options, set in the game menu |
| [`GRawInput`](#grawinput) | Takes mouse and keyboard input directly from Windows |
| [`GD3D11-RB`](#renderers) | DirectX 11 renderer |
| [Base settings](#base-settings) | Replaces your settings with a safe starting point |

You then choose what you want:

```
  1. Everything: plugins, GRawInput, renderer and base settings
  2. Everything except the base settings
  3. Only the plugins
  4. Only GRawInput
  5. Only the renderer
  6. Only the base settings
```

Choose the same again later to update. HRY also recommends [DXVK](#dxvk), mostly for AMD graphics cards.
It doesn't work on every PC, so you install it separately.

### Base Settings

**Menu: 3 → 6.** These are the files that the [Custom Config](custom_config.md) page starts from. They replace `Gothic.ini`,
`SystemPack.ini` and, if you have a DirectX 11 renderer, its `UserSettings.ini`.

- **Everything you have set is reset**, also keys, volume and plugins. Your old files go to the [backup folder](#undo-changes).
- **You pick the Polish, English or German version.** They differ in the settings for the language and the keyboard.
  English is for all other languages. If you play in English on a German keyboard, take the German one.
- The resolution is then 1920x1080. Change it in the game.
- To choose the settings yourself, use the [Custom Config](custom_config.md) page instead.

## Renderers

**Menu: 4 → 4.** Renderers don't work the same on every PC. If one causes problems, try another one:

| Renderer | About it |
|---|---|
| [`GD3D11-RB`](https://github.com/Rebrond/GD3D11-RB/releases) | **Recommended by HRY**, tested with Archolos. By Rebrond, who says that AI tools helped to make the changes |
| [`GD3D11-SaiyansKing`](https://github.com/SaiyansKing/GD3D11/releases) | By SaiyansKing. GD3D11-RB is based on it |
| [`GD3D11-kirides`](https://github.com/kirides/GD3D11/releases) | By kirides. Has a workaround for a [crash when saving](https://github.com/kirides/GD3D11/issues/614) in Archolos 2.0 |
| [`GD3D11-fyryNy`](https://github.com/fyryNy/GD3D11/releases) | By fyryNy |
| [`LegacyAltRenderer`](https://github.com/SaiyansKing/Gothic-LegacyAltRenderer/releases) | By SaiyansKing. **Not DirectX 11**, but an [alternative](#without-directx-11) if none of the others works |

HRY has only tested the first of the DirectX 11 renderers.

- Only one renderer can be installed. Your choice replaces the old one, but only after it was downloaded and checked.
- You always get the newest release, also if it's a test version. Choose the same one again to update it.
- If the graphics look wrong after a change, delete `System\GD3D11\UserSettings.ini`.
- GD3D11-RB has optional plugins. **4 → 5** lets you choose from them.

### Without DirectX 11

If no DirectX 11 renderer works, HRY recommends the `LegacyAltRenderer`. It opens a window when you start the game, where you choose
how the game runs. **HRY recommends DirectX12 there**, which needs Windows 10 or 11.

Set the resolution in `System\Gothic.ini`, with `zVidResFullscreenX` and `zVidResFullscreenY`. If you change it in the game,
the screen can stay black.

## Plugins

**Menu: 4 → 2.** Shows a list of Union plugins from [sefaris.eu](https://sefaris.eu/union/plugins). Answer with numbers or names,
or with `rec` for all recommended ones. Install a plugin again to update it.

**HRY's settings** for zUtilities, Union_QuickLoot, Union_MarvinHelper and zGamePad are optional: **4 → 3** puts them into `Gothic.ini`.

!!! warning "Plugins and tools run their own code inside the game"
    The script checks where a download comes from. It can't tell whether a plugin is safe or works with Archolos.
    Only the recommended ones were tested.

## Tools

**Menu: 4 → 6.** Two tools that HRY recommends. They aren't Union plugins. Install a tool again to update it.

### GRawInput

[GRawInput](https://github.com/SaiyansKing/GRawInput/releases) takes mouse and keyboard input directly from Windows. It helps with
fast mice, Alt+Tab and overlays. If the mouse is too fast or too slow with it, change `SpeedMultiplierX` and `SpeedMultiplierY` in
`System\GRawInput.ini`.

### DXVK

[DXVK](https://github.com/doitsujin/dxvk/releases) runs a DirectX 11 renderer through Vulkan. HRY says that this is usually best for
AMD graphics cards. **It does nothing without a [DirectX 11 renderer](#renderers)**, so install that first.

The script shows your graphics card with the Vulkan version of its driver. Pick a version of DXVK that fits:

| DXVK | Needs | For which graphics cards |
|---|---|---|
| 3, newest release | Vulkan 1.4 | New ones. For the Radeon RX 5000 and 6000, its authors recommend version 2 |
| 2.7.1 | Vulkan 1.3 | Also for the Radeon RX 5000 and 6000, but not for the RX 400, RX 500 and Vega |
| 2.6.2 | Vulkan 1.3 | Also for the Radeon RX 400, RX 500 and Vega |
| 1.10.3 | Vulkan 1.1 | Older ones |

- If one version causes problems, try an older one. It replaces the one that is there.
- **The game doesn't start or looks wrong?** Remove DXVK with **4 → 7**. It doesn't work on every PC, and its authors
  [don't officially support Windows](https://github.com/doitsujin/dxvk/wiki/Windows).

## Languages of the Game

**Menu: 4 → 1.** Not every language is on every Steam branch. The script shows the current state and the steps to switch.
If the game says that it can't find `GOTHIC.DAT`, a language without files can be the reason. As of 22 December 2026:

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

Plugins, renderers, tools and settings work the same as with Steam. These things are different:

- **For the check, the script needs a list of files from GOG.** It's less than 1 MB, and the script asks before it downloads it.
- **GOG doesn't have a list for every version.** The script then uses the one for the newest version. It only shows you the
  differences and moves no files.
- The script can't open GOG Galaxy, but it tells you where to click.
- It can't compare the game's files with the originals, and it doesn't offer to make a `system.zip`.
- If you have both versions, the script takes the one from Steam. For the other one, choose **4 → 8**.

The GOG support was tested with GOG's real file list, but not with a real installation yet.

## Undo Changes

**Plugins, tools or the renderer:** **4 → 7** removes them and puts back the files they replaced. Do this first.

**DEP and High DPI:** **4 → 10** offers to undo what is set.

**Everything else** is in a backup folder next to the game folder, for example `TheChroniclesOfMyrtana_removed\<date>`.
Copy what is inside these folders back into the game folder:

| Folder | What is in it |
|---|---|
| `unexpected` | Files that were moved out of the game folder |
| `overwritten` | Your old settings, and files replaced by restoring `System` |
| `replaced` | Files replaced by a plugin, tool or renderer. **4 → 7** puts these back |
| `uninstalled` | Files of the plugins, tools and renderers that you removed |

**Windows Defender exclusions:** Windows Security > Virus & threat protection > Manage settings > Add or remove exclusions.

## Command-Line Options

You don't need these if you use the menu. To add options, use this longer form of the command and put them at the end.
This one previews in German which files would be moved:

``` { .powershell .wrap }
& ([scriptblock]::Create((irm https://made-by-hry.github.io/Gothic-Stash/assets/sources/archolos_troubleshooting/ArcholosTroubleshooting.ps1))) -Cleanup -WhatIf -ScriptLanguage German
```

The same with the [downloaded file](#with-a-downloaded-file):

```powershell
.\ArcholosTroubleshooting.ps1 -Cleanup -WhatIf -ScriptLanguage German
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
    | `-Plugins [names]` | 4 → 2 | Installs or updates plugins, `rec` for the recommended ones |
    | `-PluginConfig [names]` | 4 → 3 | HRY's settings for plugins, `all` for all installed ones |
    | `-Renderer [name]` | 4 → 4 | Installs or updates a renderer: `RB`, `SaiyansKing`, `kirides`, `fyryNy` or `LegacyAltRenderer` |
    | `-RendererPlugins [names]` | 4 → 5 | Installs GD3D11-RB with optional plugins: names, `all` or `none` |
    | `-Tools [names]` | 4 → 6 | Installs or updates `GRawInput` or `DXVK`. A version can be added: `DXVK-3`, `DXVK-2.7.1`, `DXVK-2.6.2` or `DXVK-1.10.3` |
    | `-Uninstall <names>` | 4 → 7 | Removes plugins, tools or the renderer, `all` for everything |
    | `-GameDir <path>` | 4 → 8 | Uses this game folder |
    | `-ScriptLanguage <name>` | 4 → 9 | Language of the script: `English`, `Polish` or `German` |
    | `-Compatibility` | 4 → 10 | Shows DEP and High DPI, and offers to change them |
    | `-RestoreSystem` | 4 → 11 | Restores the `System` folder from `system.zip` |
    | `-WhatIf` | | Previews other options without changing anything |
    | `-Ignore <paths>` | | Files to leave alone, e.g. `'Data\Plugins\zUtilities.vdf'`. `*` matches anything |
    | `-UnpackTo <path>` | | With `-Renderer`: only unpacks the renderer into this folder |
    | `-Help` | | All options with examples, in English |

    Separate several names or paths with commas. Without a name, options in `[ ]` show a list and ask.

## Still Stuck?

Ask for help and add the log, `ArcholosTroubleshooting.log`. To find it, type `%LOCALAPPDATA%\ArcholosTroubleshooting` into the address
bar of a folder window. If you downloaded the script, the log is next to it. It's always in English, so that others can read it.
Look through it first, because its folder paths can include your Windows user name.

You can also try the [Technical FAQ](technical_faq.md) or create your own [Custom Config](custom_config.md).

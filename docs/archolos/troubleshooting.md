# Troubleshooting

A PowerShell script for the **Steam version** of Archolos. It finds missing files and files that don't belong in the game folder,
walks you through the setup that the game's authors recommend, and installs Union plugins and the DirectX 11 renderer.

!!! info "Fan-made tool"
    Made by HRY, a fan, not by the game's authors. Nothing changes without your yes, and no game file is ever deleted:
    whatever is moved or replaced goes to `TheChroniclesOfMyrtana_removed` next to the game folder.

## Run It

Press ++win+r++, type `powershell` and press ++enter++. This opens **Windows PowerShell**, PowerShell 7 does not work.
Paste this command with ++ctrl+v++ and press ++enter++:

```powershell
irm https://made-by-hry.github.io/Gothic-Stash/assets/sources/archolos_troubleshooting/ArcholosTroubleshooting.ps1 | iex
```

!!! tip "Running scripts is disabled on this system?"
    Windows runs only the PowerShell script files that its execution policy allows, by default often none.
    The command above isn't affected, because it runs the script's text and not a file. A downloaded `.ps1` is:
    allow scripts for the open PowerShell window only, nothing changes once it's closed:

    ```powershell
    Set-ExecutionPolicy -Scope Process Bypass -Force
    ```

    If Windows says that Smart App Control blocked the script, see [Recommended Setup](#recommended-setup).

It finds the game in your Steam libraries and first asks for its own language, English, Polish or German.
It suggests the language your game has in Steam (else the one of Windows), so usually Enter is enough:

```
Language of this script:
  1. English (recommended, because your game is in this language)
  2. Polski
  3. Deutsch
```

Then it checks the game and shows a menu:

```
What do you want to do?
  1. Check the game files
  2. Move unexpected files out of the game folder
  3. Recommended setup from the game's authors, step by step
  4. HRY's recommended extras: plugins and DirectX 11 renderer
  5. More options: languages, other plugins, uninstall
```

To give options right away, e.g. a preview of a cleanup in German, use this form instead:

```powershell
& ([scriptblock]::Create((irm https://made-by-hry.github.io/Gothic-Stash/assets/sources/archolos_troubleshooting/ArcholosTroubleshooting.ps1))) -Cleanup -WhatIf -ScriptLanguage German
```

??? note "Run it from a download instead"
    1. Download [ArcholosTroubleshooting.ps1](../assets/sources/archolos_troubleshooting/ArcholosTroubleshooting.ps1)
       into the game folder (Steam: right-click the game > Manage > Browse local files).
       It loads its translations and the plugin list from this site.
    2. Click the address bar of that folder window, type `powershell` and press ++enter++.
    3. Allow scripts for this window only (see the tip above) and start it:

    ```powershell
    Set-ExecutionPolicy -Scope Process Bypass -Force
    .\ArcholosTroubleshooting.ps1
    ```

## What It Reports

| Report | Meaning | Fix |
|---|---|---|
| `MISSING` | The game should have this file | Steam: Properties > Installed Files > Verify integrity of game files |
| `UNEXPECTED` | A mod, a leftover, or a file the game created | Menu item 2, or `-Cleanup` |

- Close the game before a cleanup. A cleanup also moves mods you added on purpose. Keep them with
  `-Ignore 'Data\Plugins\zUtilities.vdf'` (`*` matches anything).
- Logs, crash reports and `Data\$Templates$` appear whenever the game runs. They aren't a problem.
- To undo a cleanup, copy the files from `TheChroniclesOfMyrtana_removed\<date>` back into the game folder.
- The check compares file names only, it doesn't notice a damaged file with the right name.

## Recommended Setup

Menu item 3 (`-Steps`) goes through what the game's authors ask for, shows what it finds on your PC and offers to help with each step:

1. Reinstall the game completely (copy your saves first). Or, without downloading it again: move unexpected files out and verify the game in Steam.
2. Don't add Union yourself, version 2.0 includes it.
3. Add `KmLib.dll`, `Gothic2.exe` and the game folder to the exclusions of Windows Defender.
4. Turn off Smart App Control: Windows Security > App & browser control > Smart App Control settings.
   It may not be possible to turn it on again without resetting Windows.
5. Reinstall the [Microsoft Visual C++ Redistributable All-in-One](https://github.com/abbodi1406/vcredist/releases/tag/v0.107.0).
6. Make sure that your language is available, see [Languages](#languages).

Steps 3 and 5 change the whole PC, so Windows asks for admin rights for each of them.

## Plugins and Renderer

Menu item 4 (`-RecommendedExtras`) installs what HRY recommends. They were tested with Archolos, but aren't from its authors.
Get the game running without them first.

| Extra | What it does |
|---|---|
| `Union_MarvinHelper` | Extends the console and Marvin mode |
| `Union_QuickLoot` | Loots without opening the inventory |
| `zUtilities` | Many gameplay options, set in the game menu |
| `GD3D11-RB` | [DirectX 11 renderer](https://github.com/Rebrond/GD3D11-RB/releases/latest) made for Archolos |

More options (item 5) installs other plugins from [sefaris.eu](https://sefaris.eu/union/plugins) and removes what the
script installed. Run an install again to update. Plugins run their own code inside the game: the script checks that a
download comes from Sefaris or GitHub, but it can't tell whether a plugin is safe or works with Archolos.

## Languages

Not every language is on every Steam branch. More options > 1 (`-Language`) shows the current state. As of 22 December 2026:

| Language | Where to play it |
|---|---|
| Polish, English, German, Czech, Hungarian | Base branch |
| Spanish, Italian, Russian, Ukrainian | `crowdin` branch |
| Latin American Spanish | `v1.2.11` branch, the old version |
| French | Not available |

Switch the branch in Steam under Properties > Game Versions & Betas, and the language under Properties > General.
The script only opens these properties for you.

## Options

Every menu item is also an option. Add them to the command from [Run It](#run-it), several at once if you like:

| Option | What it does |
|---|---|
| `-Cleanup` | Moves unexpected files out of the game folder |
| `-WhatIf` | Previews the other options without changing anything |
| `-Steps` | The recommended setup, step by step |
| `-RecommendedExtras [all]` | HRY's recommended plugins and the renderer |
| `-Plugins [names]` | Installs Union plugins, `rec` for the recommended ones |
| `-Renderer`, `-RendererPlugins [names]` | Installs the renderer, without or with its optional plugins |
| `-Uninstall <names>` | Removes plugins or the renderer installed by the script, `all` for everything |
| `-RestoreSystem` | Restores the `System` folder from a `system.zip` in the game folder |
| `-Language [name]` | Languages of the game on each branch and how to switch |
| `-ScriptLanguage <name>` | Language of the script: `English`, `Polish` or `German`, skips the question |
| `-Ignore <paths>` | Files to leave alone in this run |
| `-GameDir <path>` | Game folder, if it isn't found automatically |
| `-Help` | All options with examples |

With any option other than `-ScriptLanguage`, there is no language question and the suggested language is used.
`-Help` and the log are always in English, so that others can help you with it. The log is in
`%LOCALAPPDATA%\ArcholosTroubleshooting`, or next to the script when it's run from a download.

Still stuck? Try the [Technical FAQ](technical_faq.md) or the [recommended config](custom_config.md).

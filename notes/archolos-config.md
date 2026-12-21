# Archolos config: sources, tool and releases

How the config files are produced, and what the Archolos 2.0 installer files showed. Status and plans: [README.md](README.md).

## Files
| Path | Role |
|---|---|
| `docs/assets/sources/archolos/` | **Single base** files (Gothic.ini, SystemPack.ini, GD3D11 UserSettings + ZENResources) |
| `docs/assets/sources/archolos_variants.json` | Fixed values per language: `{ file: { SECTION: { Key: value } } }` |
| `docs/assets/sources/archolos_plugins/*.ini` | Union plugin section templates (zUtilities, QuickLoot, MarvinHelper, zGamepad) |
| `docs/assets/javascripts/archolos_custom_config/` | Page modules: `settings` (what can be set), `sources`, `controls`, `ini`, `plugin_fields`, `build` (DOM-free), `zip_name`, `main` (DOM + ZIP) |
| `macros/custom_config.toml` | Labels, notes, plugin field overrides, script tags |
| `release.py` + `tests/pre_build.py` | Release ZIPs: `-All.zip` (en), `-All-PL.zip`, `-All-DE.zip`, `-GD3D11.zip` |
| `tests/js/` | `npm test`: ini.js, settings and builds against the real source files |

## How a file is built (page and release)
1. Base file. ZENResources are copied unchanged into each game-variant folder.
2. Page only: the ticked plugin sections are appended (skipped if the section already exists).
3. Page only: the user's settings and plugin fields are applied.
4. The language values from `archolos_variants.json` are applied last, so they win.

The page's ZIP is named `TheChroniclesOfMyrtana_MotD_<hash>.zip` (`zip_name.js`, the tag is `ZIP_NAME_TAG` in
`sources.js`). It has no Archolos version on purpose: people would think the config only works with that version
and get confused after a patch. The hash is a short SHA-256 of everything
steps 2-4 write (settings, plugins, plugin fields, language), but not of the source files. Adding a setting or changing
a default changes it, and then the pinned name in `tests/js/zip_name.test.mjs` needs an update.

Rules shared by `ini.js` and `release.py` (`patch_ini`):
- Values are **scoped by section**. Each section block is patched with only its own values, then the blocks
  are joined again. Sections and keys are case-insensitive, like the game reads them.
- Only existing `Key=` lines are replaced. Missing keys and sections are never added.
- Files are handled as bytes, because the game reads **Windows-1250 with CRLF**. User text is encoded to
  Windows-1250 (unknown characters → `?`). The sources are kept **ASCII only** (`npm test` checks it): an editor
  saved `systempack.ini` as UTF-8 and broke its comment dashes, so they're now plain `-`. `.gitattributes` marks `docs/assets/sources/**` as `-text`.

## Languages
- The base files are the **Polish 2.0 installer files with `Polish_version=0`**, standing in for English (PLACEHOLDER).
- pl: `[DEBUG] Polish_version=1`. de: `[GAME] keyboardLayout=00000407` (PLACEHOLDER).
  en and pl use the English US layout `00020409`.

## Union plugin templates
- Extracted from the first-launch Gothic.ini with `experiments/extract_plugin_sections.py`, with line endings
  normalized to CRLF (zUtilities writes mixed CRLF/LF).
- The localized zUtilities keys (`CantSave`, `CantLoad`, `NoSave`, `SaveCompleted`, `LoadCompleted`) are dropped,
  so the plugin can write them in the game's language.
- Field controls come from the comments: `enables (1) or disables (0)` → checkbox, `(N) - 'Label'` / `N - label`
  → select, anything else → text. Overrides and descriptions are in `custom_config.toml`.
- **A plugin update only needs its template replaced** with the section the game writes (paste it, keep CRLF,
  ASCII only, drop the localized zUtilities texts). Templates are exact game output: page-only defaults that differ
  go into `custom_config.toml` (`default = "..."`), hidden keys too (`hidden = true`).
- `[ZGAMEPAD]` was in the 2.0 installer's Gothic.ini, but it's a plugin section like the others, so it moved to
  `zgamepad.ini`. Its `Version` key is hidden, and `Enabled` defaults to 1 on the page (selecting it is the opt-in).
- Checked against the newest plugin sections (2026-12-21): defaults, comments and key order match, except the
  dropped localized zUtilities texts.
- Fields are written only when their plugin is ticked, and plugin sections aren't part of the release ZIPs.

## Archolos 2.0 installer findings (2026-12-15)
Test sets in `experiments/` (git-ignored):
- **init** (`archolos_2_0_init_config/`): before the first launch. This is the base.
- **first** (`archolos_2_0_first_launch_config/`): after the first launch. It contains `idComputerName`, `idUserName`,
  the GPU name and CPU thread counts, so **never commit it**.

- The first launch writes ~110 keys: plugin sections, SystemPack `[PLUGINS]`/`[CORE]`/`[MOUSE]`, machine
  auto-detection (`GpuName`, `UnzipThreadsCount`, `FPS_Limit=61`, ...) and language-specific ones
  (`[CORE] Language=POL`, Polish zUtilities texts). None of these belong in the base.
- Written by the game itself, so they're not tweaks: `BorderlessWindow=1`, `texDetailIndex=1`, `menuShowVersion=1`,
  `invCatChangeOnLast`, `spawnRemoveNpcOnlyIfEmpty`, `keyTorch`, `cheatMenu`.
- 2.0 doesn't ship a `UserSettings.ini`, and after the first launch it has only the non-default keys
  (`RainEffects`, `AtmosphericScattering`). The shipped file is an older 52-key dump that includes `[Display] Width/Height`,
  which the resolution setting needs.
- New in 2.0: `[SOUND] speechVolume`, `[ZGAMEPAD]`. `gameStartsKm` and `zFastSaveGames` are no longer written.

### Values carried over from the pre-2.0 config (to review, see README)
The base got these via `experiments/ini_rebase.py`. The script copies the values of keys that exist in both versions,
except `idComputerName`, `idUserName` and `Polish_version`, and changes only value lines,
so comments and bytes stay as in the installer.

| File | Key | 2.0 default | Base now |
|---|---|---|---|
| Gothic | `[PERFORMANCE] sightValue` / `modelDetail` | 4 / 0.5 | 6 / 1 |
| Gothic | `[ENGINE] zSndCacheSizeMaxBytes` | 20000000 | 400000000 |
| Gothic | `[ENGINE] zTexCacheSizeMaxBytes` | 32000000 | 2000000000 |
| Gothic | `[ENGINE] zVobFarClipZScale` | 4 | 6 |
| Gothic | `[ENGINE] ZMAXFPS` + `zMaxFPS` (both exist) | 0 | 61 (page setting `fpsLimit`) |
| Gothic | `[RENDERER_D3D] zFogRadial` | 1 | 0 |
| Gothic | `[VIDEO] zStartupWindowed` | 0 | 1 (page setting `startupWindowed`) |
| Gothic | `[GAME] bloodDetail` / `highlightInteractFocus` | 1 / 0 | 2 / 1 |
| Gothic | `[GAME] subTitlesAmbient` / `useSpeechReverbLevel` | 1 / 1 | 0 / 0 |
| Gothic | `[SOUND] soundVolume` / `musicVolume` | 0.5 / 0.5 | 0.600000024 / 0.449999988 |
| Gothic | `[SOUND] soundUseReverb` | 1 | 0 |
| Gothic | `[INTERNAL] soundSampleRateIndex` / `texDetailIndex` / `vidResIndex` / `menuShowVersion` | 0 / 0.400000006 / 3 / 0 | 1 / 1 / 0 / 1 |
| SystemPack | `[DEBUG] BorderlessWindow` | 0 | 1 |
| SystemPack | `[PARAMETERS] FPS_Limit` / `ReverbVolume` | 0 / 2.0 | 61 (page setting `fpsLimit`) / 0.0 |
| SystemPack | `[SHW32] reserveInMb` | 50 | 299 |

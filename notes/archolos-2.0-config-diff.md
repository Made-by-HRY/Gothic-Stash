# Archolos 2.0 config vs current sources

Compared 2026-12-15, three-way and key by key. Keys are compared case-insensitively, the way Gothic reads them.
- **init**: `notes/experiments/archolos_2_0_init_config/`, the 2.0 install before the first launch
- **first**: `notes/experiments/archolos_2_0_first_launch_config/`, the same install after the first launch
- **current**: `docs/assets/sources/archolos/system/`, saved after an older version had been run and
  possibly edited during manual tests

The experiment folders are git-ignored. That matters because **first contains personal and machine data**:
`idComputerName`, `idUserName`, GPU name and vendor, CPU thread counts. Don't commit it as-is.

## Applied (2026-12-15)

Decisions: the Polish values belong to the Polish site. Polish and English use the English US keyboard
(`00000409`), German uses its own (`00000407`). Only Polish 2.0 installer files exist so far.

- Sources rebuilt with `notes/experiments/ini_rebase.py` (git-ignored). It takes the 2.0 **init** files and copies over
  the values of all keys that also exist in the pre-2.0 sources, except `idComputerName`, `idUserName`,
  `Polish_version`. Keys only in the old files (`gameStartsKm`, `zFastSaveGames`) aren't added.
  Only value lines change, so comments, CRLF and Windows-1250 stay byte-identical to the installer.
  - `archolos/system/gothic.ini` + `systempack.ini`: the **single base** for every language (22 + 4 changed values,
    `keyboardLayout=00000409`, `Polish_version=0`). **PLACEHOLDER** for English: built from the Polish installer files.
    Replace with the real English 2.0 files when they're available (rerun the rebase script).
  - `UserSettings.ini` and ZENResources unchanged.
- Language differences live only in `docs/assets/sources/archolos_variants.json` (per file `{ Key: value }`), used by:
  - the config page JS (variant picked from `<html lang>`, unknown languages use `default`)
  - `release.py`: one full download ZIP per variant (`-All.zip` en, `-All-PL.zip`, `-All-DE.zip`), GD3D11 ZIP unchanged.
  - pl: `Polish_version=1`. de: **PLACEHOLDER** `keyboardLayout=00000407`.
- Byte-preserving read/patch/write in `main.js`.
- `.gitattributes`: `docs/assets/sources/** -text` (files renormalized to CRLF).

## Union plugin sections (2026-12-15)

`docs/assets/sources/archolos_plugins/{zutilities,quickloot,marvinhelper}.ini` = the sections the game appends to
Gothic.ini on the first launch, extracted with `notes/experiments/extract_plugin_sections.py`:
CRLF normalized (zUtilities writes mixed CRLF/LF), and the localized keys `CantSave`, `CantLoad`, `NoSave`,
`SaveCompleted`, `LoadCompleted` dropped, so the plugin adds them in the game's language (**assumption**:
missing keys are filled with defaults, like the whole section on the first launch; check in game).
Page checkboxes `plugin*` (settings.js `plugins`) append them before the user's values are written,
so future settings can target plugin keys. Caveat: `patchIni` matches keys in any section, and QuickLoot has a generic `Key=`.
Not part of the release ZIPs.

## Summary
1. **init is the right base for the sources.** first can't be shipped:
   - The game writes ~110 keys on first start (zUtilities, QuickLoot, MarvinHelper, SystemPack
     `[PLUGINS]`/`[CORE]`/`[MOUSE]`/...), so leaving them out is harmless.
   - Some of those keys are machine-specific auto-detection: `GpuName`, `GpuVendor`, `Win10AmdFix`,
     `UnzipThreadsCount=24`, `FixBink_InterpCPUCount=19`, `FPS_Limit=61`.
   - Some are language-specific: `[CORE] Language=POL`, and the `[ZUTILITIES] CantSave/...` messages are Polish.
     Shipping them to other language variants would be wrong.
2. Several values I had listed as "tweaks" in current are **written by the game on first launch**:
   `BorderlessWindow=1`, `texDetailIndex=1`, `menuShowVersion=1`, `invCatChangeOnLast`, `spawnRemoveNpcOnlyIfEmpty`,
   `keyTorch`, `cheatMenu`. They don't need to be in the sources.
3. Values where **only current differs** are manual changes (or old-version leftovers). These are the
   candidates for the recommended configuration:

   | File | Key | init = first | current |
   |---|---|---|---|
   | Gothic | `[PERFORMANCE] sightValue` | 4 | 6 |
   | Gothic | `[PERFORMANCE] modelDetail` | 0.5 | 1 |
   | Gothic | `[ENGINE] zSndCacheSizeMaxBytes` | 20000000 | 400000000 |
   | Gothic | `[ENGINE] zTexCacheSizeMaxBytes` | 32000000 (first: 100000000) | 2000000000 |
   | Gothic | `[ENGINE] zVobFarClipZScale` | 4 | 6 |
   | Gothic | `[ENGINE] zMaxFPS` | 0 (twice: `ZMAXFPS` + `zMaxFPS`) | 60 |
   | Gothic | `[ENGINE] zHighLightScale` | 1 | 0 |
   | Gothic | `[RENDERER_D3D] zFogRadial` | 1 | 0 |
   | Gothic | `[VIDEO] zStartupWindowed` | 0 | 1 |
   | Gothic | `[GAME] bloodDetail` | 1 | 2 |
   | Gothic | `[GAME] highlightInteractFocus` | 0 | 1 |
   | Gothic | `[GAME] subTitlesAmbient` | 1 | 0 |
   | Gothic | `[GAME] useSpeechReverbLevel` | 1 | 0 |
   | Gothic | `[GAME] keyboardLayout` | 00000407 (German) | 00020409 (US-International) |
   | Gothic | `[SOUND] soundVolume / musicVolume` | 0.5 / 0.5 | 0.600000024 / 0.449999988 |
   | Gothic | `[SOUND] soundUseReverb` | 1 | 0 |
   | Gothic | `[INTERNAL] soundSampleRateIndex` | 0 | 1 |
   | Gothic | `[INTERNAL] gameStartsKm`, `zFastSaveGames` | missing (2.0 doesn't write them) | 1, 1 |
   | SystemPack | `[DEBUG] Polish_version` | 1 | 0 |
   | SystemPack | `[PARAMETERS] FPS_Limit` | 0 (first: 61) | 60 |
   | SystemPack | `[PARAMETERS] ReverbVolume` | 2.0 | 0.0 |
   | SystemPack | `[SHW32] reserveInMb` | 50 | 299 |
   | SystemPack | `[DEBUG] FixBink` | 1 (first: false) | 1 |

4. **New in 2.0** and missing from current: `[SOUND] speechVolume`, the `[ZGAMEPAD]` section.
5. `[INTERNAL] idComputerName/idUserName` are `none` in init, the real machine and user name in first,
   and were anonymized to `GENERIC/USER` in current.

## GD3D11/UserSettings.ini
- init: doesn't exist, so it isn't shipped with 2.0.
- first: only 2 keys, `[Display] RainEffects=0` and `[General] AtmosphericScattering=0`.
  The 2.0 GD3D11 seems to write only non-default values.
- current: a full dump of an older GD3D11 (52 keys, including `[Display] Width/Height`).
- **Config tool impact:** the tool sets the GD3D11 resolution by replacing existing `Width=`/`Height=`
  lines. It never adds missing keys. With a sparse 2.0-style file the resolution would silently not be applied.
  Keep a file that contains those keys, or teach the patcher to add missing keys to a section.

## Encoding
- The 2.0 files are **Windows-1250**, not UTF-8: `–`/`—` dashes in SystemPack comments, and in first also
  Polish `[ZUTILITIES]` messages.
- **current `systempack.ini` has 9 `U+FFFD` replacement characters** where init has those dashes,
  present since it was added (1f5f94d, 2022-10-27). They're only in comments, so nothing is broken.
- **Config tool risk:** `main.js` reads sources with `response.text()` (UTF-8). Any Windows-1250 byte becomes
  `U+FFFD` in the generated ZIP. Fix: work byte-preserving (`arrayBuffer()` → one char per byte → patch the
  ASCII keys → back to bytes), which is encoding-agnostic.

## ZENResources
`ARCHOLOS_ENDGAME.INI` is identical in init, first and current. The other worlds weren't part of the test sets.

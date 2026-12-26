# Archolos config: sources, page and releases

## Files
| Path | Role |
|---|---|
| `docs/assets/sources/archolos/` | **Single base** files (Gothic.ini, SystemPack.ini, GD3D11 UserSettings + ZENResources) |
| `docs/assets/sources/archolos_variants.json` | Fixed values per language: `{ file: { SECTION: { Key: value } } }` |
| `docs/assets/sources/archolos_plugins/*.ini` | Union plugin section templates |
| `docs/assets/javascripts/archolos_custom_config/` | Page modules, start with the header of `main.js` |
| `macros/custom_config.toml` | Labels, notes, plugin field overrides, script tags |
| `release.py` + `tests/pre_build.py` | Release ZIPs |
| `CHANGELOG.md` + `changelog.py` | Release tag and description |
| `tests/js/` | `npm test`: the page modules against the real source files |

## How a file is built
1. Base file.
2. Page only: the ticked plugin sections are appended (skipped if the section exists).
3. Page only: the user's settings and plugin fields are applied.
4. The language values from `archolos_variants.json` are applied last, so they win.

Rules shared by `ini.js` and `release.py` (`patch_ini`):
- Values are **scoped by section**, case-insensitive. Generic keys like QuickLoot's `Key=` exist in several sections.
- Only existing `Key=` lines are replaced, missing keys and sections are never added.
- Files are handled as bytes, the game reads **Windows-1250 with CRLF**. The sources are kept **ASCII only** (tested)
  and are `-text` in `.gitattributes`.

The page's ZIP name ends with a hash of everything steps 2-4 write. Adding a setting or changing a default changes it,
then update the pinned name in `tests/js/zip_name.test.mjs`. It has no Archolos version on purpose: people would think
the config only works with that version.

### Game editions (page only)
One download button each, `EDITIONS` in `sources.js`: **Steam/GOG** gets only the INIs directly in `ZENResources/`, **Add-in/ModDB**
also the same files in a subfolder per language version (`ZEN_VARIANTS`). The edition is in the ZIP name, not in its hash.
The release ZIPs aren't split, they always have the subfolders.

### FPS limit
- **The page only sets it for GD3D11 by default**, `zMaxFPS` and `FPS_Limit` are `0` (no limit) unless the user ticks their checkbox.
  Feedback from Rebrond (2026-12): the `SystemPack.ini` limit causes issues, mostly with limits way above 59-61. Recommended instead:
  the limit of the DX11 mod, or an external tool behind a wrapper (LegacyAltRenderer + MSI Afterburner).
- The base files have the same defaults, so the release ZIPs and the troubleshooting script do too: `61` only for GD3D11. Without it nothing limits the FPS.

## Releases (`.github/workflows/main.yml`)
- Runs when the **last** commit of a push to main starts with `release:`, or manually.
- **The newest section of `CHANGELOG.md` is the release** (`changelog.py`): its heading is the tag, its text the description. Add changes to it
  along the way. After a release, start a new section above it, otherwise the next one stops because the tag exists.
- Tags are `YYYY.MM.DD.N` (N from 1) and never reused. The release is a draft until its ZIPs are attached,
  because a published release is meant to be immutable. A draft left by a failed run must be deleted before the next try.
- GitHub's generated notes come after that text. They only know merged pull requests, not commits: that's why 2026.12.21.1 only had PR #1 from 2023.

## Troubleshooting script (`archolos/troubleshooting.md`)
- `docs/assets/sources/archolos_troubleshooting/` holds copies of `ArcholosTroubleshooting.ps1`, `archolos-plugins.json` and `archolos-texts/`
  from the separate `archolos-troubleshooting` project (next to this repo). Update by copying all of them unchanged, `$BASE_URL` is already set there.
- The hosted script reads the plugin list and the pl/de texts (`archolos-texts/<id>.json`, UTF-8) from `$BASE_URL`,
  also when it was downloaded alone, so the page only offers the `.ps1` for download.
- **It also loads HRY's settings from this repo** (`$CONFIG_URL` = `docs/assets/sources/`): `archolos/system/` (`gothic.ini`, `systempack.ini`,
  `GD3D11/UserSettings.ini`), `archolos_variants.json` and `archolos_plugins/*.ini`. Renaming or moving them breaks the script,
  the paths are in `$BASE_CONFIGS`, `$VARIANT_FILE` and `$PLUGIN_CONFIGS`. GitHub Pages is case-sensitive.
- Keep the script ASCII: Windows PowerShell reads a downloaded file without BOM as ANSI. `irm` returns it as a string
  even when served as `application/octet-stream` (checked with 5.1, not yet against GitHub Pages).
- **The page offers two ways to start, `irm ... | iex` first and the download second.** HRY prefers the command (decided 2026-12-26), because players then
  always get the newest version. uBlock Origin blocks copy buttons for that command on all sites, as a possible ClickFix attack (rule
  `prevent-clipboard-write` in uAssets `filters/filters-general.txt`, checked 2026-12-23), but not copying by hand. So the page explains the warning
  right below the command. Don't reword the command to get past it. Sites with install commands can ask for an exception, e.g. uAssets issue 35609.
- Don't recommend "Run with PowerShell" in the right-click menu: Windows 11 (26200) runs it with `-file` and without `Bypass`, so with the default
  policy the window just closes.
- The page (en, pl, de) repeats things from the script, compare them after an update:
    - menu texts and numbers, also written as **4 → 2**: `$MENU_ITEMS`, `$MORE_ITEMS`, translations in `archolos-texts/`
    - languages table: `$GAME_LANGUAGES`, date in `$GAME_LANGUAGES_DATE`
    - renderers: `$RENDERERS`, tools: `$TOOL_LIST`, DXVK table: `$DXVK_VERSIONS`
    - recommended extras: `"recommended":true` in `archolos-plugins.json` and `InExtras` in `$TOOL_LIST`, their menu (3 → 6): `Select-RecommendedExtra`
    - the readme of the script project explains all of it, and its `notes/plan.md` says what changed for the page

## Union plugin templates
- **A plugin update only needs its template replaced** with the section the game writes: keep CRLF and ASCII, and drop the
  localized zUtilities texts (`CantSave`, `CantLoad`, `NoSave`, `SaveCompleted`, `LoadCompleted`), so the plugin writes
  them in the game's language.
- Templates are otherwise exact game output. Different page defaults and hidden keys go into `custom_config.toml`.
- Field controls come from the comments: `enables (1) or disables (0)` → checkbox, `(N) - 'Label'` / `N - label` → select,
  anything else → text.
- Last checked against the newest plugin sections: 2026-12-21.

## Base files
- They're the **Polish 2.0 installer files with `Polish_version=0`**, standing in for English (PLACEHOLDER), taken
  before the first launch. pl sets `Polish_version=1`, de sets `keyboardLayout=00000407` (PLACEHOLDER).
- The first launch adds ~110 machine and language specific keys, none belong in the base. **Never commit a first-launch
  dump** (`experiments/archolos_2_0_first_launch_config/`): it has `idComputerName`, `idUserName` and hardware info.
- 2.0 ships no `UserSettings.ini` and writes only non-default keys. The one here is an older full dump, which has the
  `[Display] Width/Height` that the resolution setting needs.

### Values carried over from the pre-2.0 config (to review)
| File | Key | 2.0 default | Base now |
|---|---|---|---|
| Gothic | `[PERFORMANCE] sightValue` / `modelDetail` | 4 / 0.5 | 6 / 1 |
| Gothic | `[ENGINE] zSndCacheSizeMaxBytes` | 20000000 | 400000000 |
| Gothic | `[ENGINE] zTexCacheSizeMaxBytes` | 32000000 | 2000000000 |
| Gothic | `[ENGINE] zVobFarClipZScale` | 4 | 6 |
| Gothic | `[RENDERER_D3D] zFogRadial` | 1 | 0 |
| Gothic | `[GAME] bloodDetail` / `highlightInteractFocus` | 1 / 0 | 2 / 1 |
| Gothic | `[GAME] subTitlesAmbient` / `useSpeechReverbLevel` | 1 / 1 | 0 / 0 |
| Gothic | `[SOUND] soundVolume` / `musicVolume` | 0.5 / 0.5 | 0.600000024 / 0.449999988 |
| Gothic | `[SOUND] soundUseReverb` | 1 | 0 |
| Gothic | `[INTERNAL] soundSampleRateIndex` / `vidResIndex` | 0 / 3 | 1 / 0 |
| SystemPack | `[PARAMETERS] ReverbVolume` | 2.0 | 0.0 |
| SystemPack | `[SHW32] reserveInMb` | 50 | 299 |

Settled, so not listed: page settings (`zMaxFPS`, `FPS_Limit`, `zStartupWindowed`) and values the game writes itself
(`BorderlessWindow`, `texDetailIndex`, `menuShowVersion`).

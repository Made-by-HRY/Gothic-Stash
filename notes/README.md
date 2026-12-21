# Notes

Status and plans live **only in this file**. The topic notes hold reference facts that stay true:

- [zensical.md](zensical.md): Zensical facts and gotchas found on this site
- [i18n.md](i18n.md): how translations are laid out and built
- [archolos-config.md](archolos-config.md): the Archolos config sources, the config tool and the release ZIPs
- `experiments/`: git-ignored scratch space (installer dumps, one-off scripts, repro sites)

Every item says **why**. Move items between the sections instead of deleting them, so the reasoning isn't lost.
Last reviewed: 2026-12-16.

## In progress / waiting

- **Commit the current work.** Everything since `2a0a0b0` is uncommitted: section-scoped INI, plugin fields,
  annotations, `build.js` and the JS tests, the release workflow, these notes.
  *Why:* none of it is deployed or tested in CI yet.
- **First CI runs.** Neither workflow has run since the changes.
  *Why:* `actions/setup-node@v6` was never checked against GitHub. The privacy plugin downloads assets only in CI.
  The release flow (draft → publish, `YYYY-MM-DD[.N]` tags) has never run.
- **Repository settings (only the owner can change them):**
  - Pages → Source → **GitHub Actions**. *Why:* `docs.yml` deploys through Actions, not the `gh-pages` branch.
  - Releases → **Enable release immutability**. *Why:* the workflow is built for it,
    but only this setting actually makes releases immutable.
  - Delete the old `gh-pages` branch after the first Actions deploy. *Why:* it's the MkDocs output and is no longer updated.
- **Check in game (assumptions in the shipped files):**
  - zUtilities fills in the dropped `CantSave`/`CantLoad`/`NoSave`/`SaveCompleted`/`LoadCompleted` texts
    in the game's language. *Why:* the templates leave them out so other languages don't get Polish texts.
  - The `[ZGAMEPAD]` settings do what their labels say, and whether `[GAME] enableJoystick=0` gets in their way.
    *Why:* the section has no comments, the labels are guessed from the key names.
  - The QuickLoot and MarvinHelper field descriptions are guessed from the key names.
    *Why:* those plugins write no comments, so a wrong description would mislead users.

## Planned

- **Real English 2.0 base files.** Replace `archolos/system/gothic.ini` and `systempack.ini`, which are now the
  Polish installer files with `Polish_version=0`, and rerun the rebase.
  *Why:* English and German users get Polish installer defaults wherever the languages differ.
- **German keyboard layout.** Confirm `00000407` (the placeholder in `archolos_variants.json`).
  *Why:* it was set from the earlier decision, not from German 2.0 files.
- **Review the 22 + 4 values taken from the pre-2.0 config** (table in archolos-config.md).
  *Why:* some are probably leftovers from manual tests, not recommendations, e.g. the volumes
  and `reserveInMb=299`. `zStartupWindowed`, `zHighLightScale` and the FPS limits are settled (page settings). Every user gets them.
- **GD3D11 `UserSettings.ini` for 2.0.** Keep the old 52-key file, or let the patcher add missing keys.
  *Why:* 2.0 writes only non-default keys. A sparse file without `[Display] Width/Height` would silently ignore
  the resolution setting.
- **Move `experiments/ini_rebase.py` and `extract_plugin_sections.py` to a tracked `tools/` folder.**
  *Why:* both are needed again when the English files arrive, and git-ignored files can get lost.
- **Polish plugin field descriptions** (the `pl` entries in `macros/custom_config.toml`).
  *Why:* the Polish page shows English annotations for every plugin field.
- **Page tests with Playwright for Python** (uv dev dependency, `channel="msedge"`, so no browser download).
  *Why:* the hidden plugin tables, tooltip positions and the download were only checked with throwaway Edge
  harness pages (`experiments/harness_plugins.html`). Needs your OK, because it's a new tool.
- **i18n polish:**
  - Language picker stays on the current page. *Why:* it now jumps to the other language's home page,
    and `mkdocs-static-i18n` used to keep the page.
  - A "not translated yet" banner on fallback pages. *Why:* pl/de silently show English text.
  - Hide `de` from the picker until it has content. *Why:* it's 100% English fallback.
  - Translate the palette toggle labels. *Why:* they're English in every language.
- **Follow Zensical's own i18n.** *Why:* a native solution could replace `build_docs.py` and its staging.
- **Rounded corners on the config inputs** in `extra.css`. *Why:* to match the `modern` theme, cosmetic only.

## Done

Grouped by topic. The details are in the linked notes.

- **Zensical instead of MkDocs + Material** (0.1.6, `zensical.toml`, theme variant `modern`).
  *Why:* Material for MkDocs is in maintenance mode, and Zensical is its successor from the same authors.
- **i18n through `docs_i18n/<lang>/` + `build_docs.py`**, with English fallback per file. → [i18n.md](i18n.md)
  *Why:* Zensical has no i18n plugin, and builds one language per config.
- **uv project** (`pyproject.toml`, `uv.lock`) and **Pages deployment through Actions**.
  *Why:* reproducible builds, and Zensical has no `gh-deploy`.
- **minify** and **privacy** plugins (both native).
  *Why:* smaller pages, and no third-party requests from visitors. SRI hashes stay valid on the self-hosted copies.
- **Config page:**
  - Modular ES modules (`settings`, `sources`, `controls`, `ini`, `plugin_fields`, `build`, `main`).
    *Why:* new settings and sections need only data changes.
  - Tables and labels generated by macros from `macros/custom_config.toml`, with English fallback.
    *Why:* each row is defined once for every language.
- **Archolos 2.0 sources:**
  - Rebuilt from the 2.0 installer files, with the old tuned values carried over.
    *Why:* the first-launch dump contains machine and personal data.
  - One base file set, with language differences in `archolos_variants.json`, shared by the page and `release.py`.
    *Why:* one source of truth for the website and the release ZIPs.
  - Byte-preserving Windows-1250 handling, and `.gitattributes` `-text` on the sources.
    *Why:* reading the files as UTF-8 corrupted characters, and Git normalized the CRLF line endings.
  - INI values scoped by section everywhere. *Why:* generic keys like QuickLoot's `Key=` exist in several sections.
- **Union plugins:** optional zUtilities/QuickLoot/MarvinHelper sections, plus field tables with annotations
  that stay hidden until the plugin is ticked. *Why:* users can set up plugins before the first launch.
- **Annotations:** the inventory columns warning (⚠️ icon + tooltip), and a CSS fix for tooltips in table cells.
  *Why:* Zensical 0.1.6 puts table-cell tooltips far off screen → [zensical.md](zensical.md).
- **Release workflow:** `release:` commits or a manual run create a draft, attach the ZIPs, then publish.
  Tags are never reused. The JS tests run first. *Why:* releases are meant to be immutable.
- **JS tests** (`npm test`, 42 tests, Node 26 at `C:\MySloppyFiles\Tools\NodeJS`).
  *Why:* the page builds the config files in the browser, and the tests check them against the real source files.

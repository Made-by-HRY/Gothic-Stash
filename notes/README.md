# Notes

Open work lives **only in this file**, finished items are removed (Git has the history). Reference facts:

- [zensical.md](zensical.md): Zensical gotchas found on this site
- [i18n.md](i18n.md): how translations are laid out and built
- [archolos-config.md](archolos-config.md): config sources, the config page and the release ZIPs
- `experiments/`: git-ignored scratch space (installer dumps, one-off scripts, repro sites)

Last reviewed: 2026-12-21.

## Before / after the first push

Repository settings, only the owner can change them:
- Pages → Source → **GitHub Actions**, before pushing: `docs.yml` deploys through Actions, not the `gh-pages` branch.
- Environments → `github-pages` → deployment branches must allow `main` (it may only allow `gh-pages` from the old setup).
- Releases → **Enable release immutability**: the release workflow is built for it, but only this setting enforces it.
- Delete the `gh-pages` branch after the first Actions deploy, it's the old MkDocs output.

## Check in game

- zUtilities fills in the dropped `CantSave`/`CantLoad`/`NoSave`/`SaveCompleted`/`LoadCompleted` texts in the game's language.
- The `[ZGAMEPAD]`, QuickLoot and MarvinHelper field descriptions are right, they're guessed from the key names.
- Whether `[GAME] enableJoystick=0` gets in the way of zGamepad.

## Planned

- **Real English 2.0 base files** for `gothic.ini` and `systempack.ini`, now the Polish installer files with
  `Polish_version=0`. Rerun `experiments/ini_rebase.py` on them.
- **German keyboard layout**: confirm `00000407` in `archolos_variants.json` with German 2.0 files.
- **Review the values carried over from the pre-2.0 config** (table in archolos-config.md). Some are probably
  leftovers from manual tests, e.g. the volumes and `reserveInMb=299`, and every user gets them.
- **GD3D11 `UserSettings.ini` for 2.0**: keep the old 52-key file, or let the patcher add missing keys. 2.0 writes only
  non-default keys, and without `[Display] Width/Height` the resolution setting would be silently ignored.
- **Page tests with Playwright for Python** (`channel="msedge"`, no browser download). Needs the owner's OK, it's a new tool.
- **Translate the palette toggle labels**, they're English in every language.
- **Rounded corners on the config inputs**, to match the `modern` theme.

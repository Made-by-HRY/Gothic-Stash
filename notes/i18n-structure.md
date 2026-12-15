# i18n structure after the Zensical migration

Status: **implemented** (2026-12-15). Decided earlier the same day.

## Why it has to change

The old site used `mkdocs-static-i18n` (suffix style: `index.en.md` / `index.pl.md`,
`nav_translations`, `material_alternate`). Zensical has no i18n plugin yet. It supports
only one language per build (`theme.language`), plus a language picker (`extra.alternate`)
that links between separately built sites. Zensical silently ignores unknown plugins
such as `i18n`, so a leftover config would not error.

## Layout

- `docs/` holds the **English** content. English is the default language and the source of truth.
- `docs_i18n/<lang>/` holds translations, one subfolder per language (`pl`, `de`).
- Each translated file uses the **same relative path and filename** as its English file
  (no `.pl.md` suffixes):
  - `docs/archolos/custom_config.md`
  - `docs_i18n/pl/archolos/custom_config.md`
- A language folder only needs the files that are actually translated. It may also be missing
  entirely (`de` currently is), in which case the whole language is English fallback.
- `docs_i18n/languages.toml` lists the languages, their display names and nav title translations.
  It replaces the old `nav_translations`.

## Build (`build_docs.py`, run in CI by `.github/workflows/docs.yml`)

For each language in `languages.toml`:

1. Copy `docs/` (including `assets/`) to `build/i18n/<lang>/docs/`. Dotfiles are skipped.
2. For non-default languages, copy `docs_i18n/<lang>/` over it. Missing files stay English (fallback).
3. Write `build/i18n/<lang>/zensical.toml`, derived from the root `zensical.toml` with:
   `theme.language`, translated `nav` titles, a shared `extra.alternate` list, and
   `site_url` + `<lang>/`.
4. Run `zensical build` on it, then copy the output to `site/` (en) or `site/<lang>/`.

The script prints, for each language, which pages fall back to English and which translations
have no English original. It fails early on misconfiguration, such as an undeclared `docs_i18n`
folder or a `docs/<lang>` folder that would clash with the output folder.

Commands:
- `uv run zensical serve`: live preview of English only. It uses the root `zensical.toml` directly.
- `uv run python build_docs.py [--strict] [pl ...]`: full multilingual build into `site/`.
  To preview: `uv run python -m http.server -d site`. Language picker links point to `/Gothic-Stash/...`
  so they only work when served under that path.

## Decisions taken

- English stays at the root `/Gothic-Stash/` and translations go under `/Gothic-Stash/<lang>/`.
  This is the same URL scheme as the old static-i18n site, so existing links keep working.
- Each language build gets its own copy of `assets/`. The duplication is small, and relative
  paths behave the same in every language.

## Shared page parts via macros (prototype, 2026-12-15)

Prototype in `notes/experiments/macros/` (git-ignored). Zensical's built-in `macros` plugin renders
`{{ settings_table("mouseSensitivity", ...) }}` and `{{ custom_config_scripts() }}` on the custom config page.
Labels per row ID and language plus the script tags (with SRI) live in `macros/custom_config.toml`,
and a missing translation falls back to English per label. The output is byte-identical to the
hand-written tables for en/pl/de.
- Zensical loads the macro module as a single file from the project root (`<name>.py` or `<name>/__init__.py`).
  No relative imports, and `build_docs.py` must copy it into each language's stage folder.
- `render_by_default = false`, so only pages with `render_macros: true` front matter are templated.
- `pymdownx.snippets` was considered: it only includes whole files or sections, with no parameters and
  no per-key fallback, so a missing translated row would break the include instead of falling back.

## Open points

- [ ] Should English fallback pages in pl/de show a "not translated yet" banner?
- [ ] The language picker links to the language's home page, not the same page in the other language
      (static-i18n linked to the same page). Check whether Zensical can keep the current page.
- [ ] The palette toggle labels ("Switch to dark mode") are English in every language, as they were before.
- [ ] `de` has no content yet, so it is all English fallback. Consider hiding it from the picker until it has some.

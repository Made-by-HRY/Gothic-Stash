# i18n structure after the Zensical migration

Status: **decided**, not yet implemented. Written 2026-12-15.

## Why it has to change

The current site uses `mkdocs-static-i18n` (suffix style: `index.en.md` / `index.pl.md`,
`nav_translations`, `material_alternate`). Zensical has no i18n plugin yet. It supports
only one language per build (`theme.language`), plus a language picker (`extra.alternate`)
that links between separately built sites.

## Decision

- `docs/` holds the **English** content. English is the default language and the source of truth.
- `docs_i18n/<lang>/` holds translations, one subfolder per language. Start with:
  - `docs_i18n/pl/`
  - `docs_i18n/de/`
- Each translated file uses the **same relative path and filename** as its English file
  (no `.pl.md` suffixes), for example:
  - `docs/archolos/custom_config.md`
  - `docs_i18n/pl/archolos/custom_config.md`
- A language folder only needs the files that are actually translated.

## Deployment (CI)

For each language in `docs_i18n/`:

1. Start from a copy of `docs/` (English base, including `assets/`).
2. Copy `docs_i18n/<lang>/` over it, so translated files replace the English ones.
   Any file **missing** under `docs_i18n/<lang>/` stays as the English copy (fallback).
3. Build that merged tree with Zensical, setting `theme.language = <lang>` and the
   output to `site/<lang>/`.

English builds from `docs/` to the site root (or `site/en/`, still to decide).
Every build shares the same `extra.alternate` list so the language picker links them together.
The whole `site/` is then deployed to GitHub Pages in one go.

## Open points

- [ ] English at the root `/` or at `/en/`? This changes the `alternate` links and existing URLs.
      The current static-i18n setup serves `en` at the root and `pl` at `/pl/`.
- [ ] Nav titles per language (this replaces `nav_translations`). Options are a small
      per-language config override, generated in CI, or nav titles taken from page titles.
- [ ] Where the build script lives (small Python script next to `release.py`, run by the workflow).
- [ ] Should English fallback pages in pl/de show a "not translated yet" banner?
- [ ] Move existing files: `*.en.md` → `docs/*.md`, `*.pl.md` → `docs_i18n/pl/*.md`.
- [ ] `de` is new. There is no German content yet, so at first it will be all English fallback.

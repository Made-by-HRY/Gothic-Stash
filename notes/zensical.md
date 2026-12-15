# Zensical: facts and gotchas

Checked against Zensical **0.1.6** (2026-12-15). Zensical changes quickly, so re-check before relying on these.
Status and plans: [README.md](README.md).

## Config and CLI
- Everything goes under `[project]` in `zensical.toml`. `docs_dir` must be relative (not `.`), and `site_dir`
  must be inside the project root, which is the config file's folder. That's why `build_docs.py` stages each language
  in its own folder with its own config.
- CLI: `zensical build [-f CONFIG] [-c/--clean] [-s/--strict]`, `zensical serve`, `zensical new`.
  There is no `gh-deploy`, so publish with the Pages Actions workflow (`.github/workflows/docs.yml`).
- Install: `uv add --dev zensical`. The uv symlink link mode isn't supported. The docs advise against CI caches for now.
- `theme.name` `material` and `zensical` both mean the built-in theme. `variant` is `modern` (default) or `classic`.
  Both produce the same markup and Material class names and differ only in CSS (fonts, white header, pill buttons).
  `extra.js`, `extra.css` and the config scripts work with both.

## Plugins
- **Allow-list only** (`_PLUGIN_UNSUPPORTED_OPTIONS` in `zensical/config.py`). Supported plugins are reimplemented
  inside Zensical, so their packages aren't installed. **Unknown plugins (e.g. `i18n`, `minify_html`) are dropped
  silently, even with `--strict`.**
- Search is built in and on by default.
- **minify** (native Rust: OXC for JS, SWC for CSS): files in `js_files`/`css_files` are output as `*.min.*`,
  and only `extra_javascript`/`extra_css` references are updated. **Don't list files that pages load from raw HTML**
  (e.g. `archolos_custom_config/*.js`), or those references break.
- **privacy** (native): downloads external assets to `assets/external/<host>/<path>` and keeps
  `integrity`/`crossorigin`/`referrerpolicy`. `assets_exclude` patterns match `host/path` without the scheme.
  Excluded here: `unpkg.com/*` (lazy-loaded theme features this site doesn't use) and GitHub badges
  (they must stay live). Without network, the downloads become warnings, and `--strict` turns those into failures.
  A host with a port becomes a folder name with `:` and fails on Windows (`os error 123`).
  It doesn't cover requests that run in the visitor's browser, like the repo stats widget calling `api.github.com`.
- **macros** (native): see [i18n.md](i18n.md#shared-page-parts-macros).

## Markdown
- **Raw HTML URLs are rewritten as relative to the `.md` file**, like Markdown links (MkDocs used the page URL).
  So the `<script src>` on `archolos/custom_config.md` is `../assets/...`. URLs built in JS at runtime aren't rewritten.
- Setting `markdown_extensions` replaces the defaults, except that `toc` and `tables` are always added.
  In use: tables, attr_list, admonition, pymdownx.details, pymdownx.superfences, md_in_html.
- **Annotations** work on any block wrapped in `<div class="annotate" markdown>`, followed by an ordered list.
  Tables can't take attr_list classes, so they need this wrapper.
- **Annotations in table cells are misplaced:** the tooltip offset comes from the marker's `offsetTop/Left`, which are
  relative to the `<td>`, but the tooltip is positioned against the page. It ended up ~2000px above the marker
  and looked like it had no content. The fix is in `extra.css`: `.annotate td { position: relative }` plus
  `overflow: visible` on the table wrappers. Repro: `experiments/annot/`.
- **md_in_html blocks inside indented `???`/`!!!` content break:** the details close early and the list turns into
  a code block. Use a `<details class="abstract" markdown><summary>…</summary>` element instead.

## Language
- One language per build (`[project.theme] language`). The picker is `extra.alternate`, with absolute links.
  Custom UI texts: `overrides/partials/languages/custom.html` with `language = "custom"`.

## Sources
- https://zensical.org/compatibility/ · https://zensical.org/compatibility/mkdocs/migration/
- https://zensical.org/docs/setup/language/ · https://zensical.org/docs/setup/basics/
- https://zensical.org/docs/publish-your-site/

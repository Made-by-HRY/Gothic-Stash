# Zensical: gotchas

Checked against Zensical **0.1.6** (2026-12-15). It changes quickly, so re-check before relying on these.

## Config
- `docs_dir` must be relative (not `.`) and `site_dir` inside the config file's folder. That's why `build_docs.py`
  stages each language in its own folder with its own config.
- No `gh-deploy`: publish with `.github/workflows/docs.yml`. The docs advise against CI caches for now.
- Theme `variant` `modern` and `classic` share the markup and class names and differ only in CSS.

## Plugins
- **Allow-list only**: supported plugins are reimplemented natively. **Unknown ones (e.g. `i18n`, `minify_html`) are
  dropped silently, even with `--strict`.**
- **minify**: `js_files`/`css_files` are output as `*.min.*`, and only `extra_javascript`/`extra_css` references are updated.
  **Don't list files that pages load from raw HTML** (e.g. `archolos_custom_config/*.js`), those references break.
- **privacy**: downloads external assets to `assets/external/` and keeps `integrity`.
  - Failed downloads are warnings, so `--strict` builds need network access or a filled `.cache`.
  - `assets_exclude` patterns match `host/path` without the scheme.
  - A host with a port fails on Windows (`:` in the folder name, `os error 123`).
  - Requests made by scripts in the visitor's browser aren't covered, like the repo stats widget calling `api.github.com`.

## Markdown
- **Raw HTML URLs are relative to the `.md` file**, like Markdown links (MkDocs used the page URL).
  URLs built in JS at runtime aren't rewritten.
- Setting `markdown_extensions` replaces the defaults, except `toc` and `tables`.
- **Annotations** work on any block in `<div class="annotate" markdown>` followed by an ordered list.
  Tables need this wrapper, they can't take attr_list classes.
- **Annotation tooltips in table cells are misplaced** (far above the marker, looks like no content): the offset is
  relative to the `<td>`. Fixed in `extra.css` (`.annotate td`), repro in `experiments/annot/`.
- **md_in_html blocks inside indented `???`/`!!!` content break.** Use
  `<details class="abstract" markdown><summary>…</summary>` instead.

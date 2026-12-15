# Zensical migration – reference

Gathered 2026-12-15. Zensical is changing quickly, so re-check the facts below before relying on them.
See also: [i18n-structure.md](i18n-structure.md).

## Migration status (2026-12-15)

Done, using Zensical 0.1.6, managed with uv:
- `pyproject.toml` + `uv.lock` (dev group: `zensical`, `tomli-w`) replace `requirements.txt`.
- `zensical.toml` replaces `mkdocs.yml` (theme `variant = "modern"`).
- Content restructured into `docs/` + `docs_i18n/<lang>/` and built by `build_docs.py`. See [i18n-structure.md](i18n-structure.md).
- `.github/workflows/docs.yml` now deploys through GitHub Pages Actions instead of `mkdocs gh-deploy`.

Still needs a manual step: **Repo Settings → Pages → Source → "GitHub Actions"**.
After the first successful deploy, the old `gh-pages` branch can be deleted.

### Gotchas found while migrating (verified)
- **Raw HTML relative URLs are rewritten as relative to the .md file**, like Markdown links.
  MkDocs left them untouched, so they used to be relative to the page URL.
  `<script src="../../assets/...">` in `archolos/custom_config.md` became `../../../assets/...`
  (broken). The fix is to write it relative to the source file: `../assets/...`.
  URLs computed in JS at runtime (e.g. `gUrlPrefix`) are not rewritten and are still relative to the page URL.
- Unknown plugins (e.g. `i18n`) are **silently ignored**. Search is built in and enabled by default
  (options: `enabled`, `separator`).
- With `markdown_extensions` set, `toc` and `tables` are always added. Without it, Zensical
  applies its own larger default set.
- `theme.name` `material` / `zensical` both map to the built-in theme. The default variant is `modern`.
- `docs_dir` must be relative and `site_dir` must be inside the project root, which is the folder
  of the config file. That is why `build_docs.py` stages each language in its own folder with its own config.
- **Plugins are matched against a fixed allow-list** (`_PLUGIN_UNSUPPORTED_OPTIONS` in `zensical/config.py`).
  Supported plugins are reimplemented inside Zensical, so their Python packages are *not* installed.
  Anything not on the list is dropped silently, even with `--strict`.
- **minify**: `mkdocs-minify-plugin` is supported natively, with the full option set
  (`minify_html/js/css`, `minify_inline_js/css`, `js_files`, `css_files`, `cache_safe`, `htmlmin_opts`).
  The engine is Rust inside the Zensical binary (SWC for CSS, OXC for JS). Files in `js_files`/`css_files`
  are emitted as `*.min.js`/`*.min.css`, and the originals are removed from the output. Only
  `extra_javascript`/`extra_css` references are updated, so files loaded from raw HTML in pages must not be listed.
- **minify_html** (`mkdocs-minify-html-plugin`, the Rust `minify-html` based one) is **not supported**.
  It is not on the allow-list and was verified to be silently ignored (output not minified, no warning).
  It isn't needed, because the built-in `minify` already runs natively.
- **privacy**: **enabled** 2026-12-15 with `assets_exclude = ["unpkg.com/*", "github.com/*/badge.svg"]`.
  At the same time the config page moved to JSZip 3.10.2 `jszip.min.js` (SRI checked against the cdnjs API
  and the npm dist). FileSaver.js 2.0.5 is still the latest version.
  Builds without network log privacy download warnings, and `--strict` turns those into failures. CI has network.
  Supported natively with Material's options
  (`assets`, `assets_fetch_dir`, `assets_include`/`assets_exclude`, `links`, `cache_dir`, ...).
  Exclude patterns match `host/path` without the scheme (e.g. `unpkg.com/*`), verified offline.
  External assets it picks up on this site:
  - cdnjs `jszip` 3.10.1 + `FileSaver.js` 2.0.5 (custom config page)
  - Google Fonts CSS for Inter / JetBrains Mono (every page, `modern` variant)
  - Steam UGC screenshot in `archolos/technical_faq.md`
  - GitHub Actions badges on `index.md`. Self-hosting them would freeze the status at build time → exclude.
  - unpkg URLs inside the theme bundle (mermaid, pyodide, ace, glightbox), loaded lazily only when a
    feature is used, and none are used here. Without an exclude they'd be downloaded for nothing.
  Not covered: the repo stats widget fetches `api.github.com` at runtime in the visitor's browser.
  **Verified with a local mirror** (experiment in `notes/experiments/privacy/`, git-ignored): the plugin
  downloads the scripts to `assets/external/<host>/<path>` and rewrites `src` to the local copy, keeping
  `integrity` / `crossorigin` / `referrerpolicy`. The copies are byte-identical (SHA-512 matches), the browser
  accepts them, and the config tool builds the full 73-file ZIP from the self-hosted libraries.
  Gotcha: the host becomes a folder name, so a URL with a port (`host:8080`) fails on Windows (`os error 123`).
  This doesn't matter for real CDN URLs.
  Local sandbox: Zensical (and Python in general) has no outbound network here, only PowerShell does.
  So local experiments need a mirror on `127.0.0.1:80`, while CI downloads normally.
- CLI: `zensical build [-f CONFIG] [-c/--clean] [-s/--strict]`, `zensical serve`, `zensical new`.
- **Theme variant: now `modern`** (switched 2026-12-15). `classic` and `modern` produce almost identical HTML.
  The same Material class names are used (`.md-sidebar__inner`, `nav > ul` with `md-nav__toggle` checkboxes,
  `article.md-content__inner`, runtime `md-typeset__table` wrapper), and the same breakpoints and palette
  colors/CSS variables are defined. Modern only differs in CSS and a few extras: Inter / JetBrains Mono fonts,
  a white header (primary color used for accents only), pill-shaped `.md-button` without a border,
  a highlighted active nav item, and a floating TOC button on mobile (`md-sidebar-button`).
  Headless Edge screenshots (desktop + 700px) confirmed that `extra.js` (nav expansion), `extra.css`
  and `archolos_custom_config/*.js` (inputs, table layout, download button) work unchanged in `modern`.

## State of this repo before the migration

- `requirements.txt`: `mkdocs-material<9.1`, `mkdocs-static-i18n<0.54` (both quite old).
- `mkdocs.yml`: theme `material`, light/dark palette toggle (green / light green),
  feature `navigation.indexes`, plugins `search` + `i18n` (en, pl), extensions `tables`, `attr_list`,
  `extra_javascript: assets/javascripts/extra.js`, `extra_css: assets/stylesheets/extra.css`, explicit `nav`.
- `.github/workflows/docs.yml`: `mkdocs gh-deploy --remote-branch gh-pages --no-history --force --clean`,
  skipped for commits that start with `build-zip:`.
- `.github/workflows/main.yml` (zip release) does not depend on MkDocs. It only uses `docs/assets/sources/`,
  so it is unaffected unless those paths move.

## Key facts from the Zensical docs

### Compatibility
- Zensical reads an existing `mkdocs.yml`. The docs say nav, theme, extra and plugins work
  "without changes". `zensical build` and `mkdocs build` can run against the same config.
- Moving to `zensical.toml` is **optional**. The docs also mention a future "Zensical Studio" tool to help with that move.
- Unsupported `mkdocs.yml` key: `hooks` (not used here).
- Theme variant: `theme.variant: classic` (keeps the Material look) or `modern`.
- Extra CSS/JS work unchanged with the `classic` variant.
- Templates use MiniJinja instead of Jinja. Material ≥ 9.6.18 overrides should generally work (no overrides here).
- Plugins: there is a "growing list of plugin replacements". **There is no i18n plugin**. Search status still needs checking.

### CLI differences vs MkDocs
- No `gh-deploy`. Use the GitHub Actions Pages workflow (below).
- No `get-deps`. Declare dependencies in `pyproject.toml` / requirements.
- No `--theme`, `--use-directory-urls` or `--site-dir` flags. Use config keys (`site_dir`, `use_directory_urls`).
- `zensical build --clean`, `zensical serve`, `zensical new`.

### Language
- One canonical language per project/build: `theme.language: pl` (TOML: `[project.theme] language = "pl"`).
  `pl` and `de` are both listed as complete.
- Language picker:
  ```yaml
  extra:
    alternate:
      - name: English
        link: /Gothic-Stash/
        lang: en
      - name: Polski
        link: /Gothic-Stash/pl/
        lang: pl
  ```
  `link` must be absolute. If it has no domain, the `site_url` domain is prepended
  (check how the `/Gothic-Stash/` project path is handled).
- Custom UI translations: `overrides/partials/languages/custom.html`, `language = "custom"`.

### zensical.toml basics (if/when converting)
- Everything goes under `[project]`: `site_name` (required), `site_url`, `docs_dir` (cannot be `.`), `site_dir`,
  `use_directory_urls`, `exclude_docs`, `not_in_nav`, `dev_addr`, `watch`, `[project.extra]`, `[project.theme]`.
- See the root `zensical.toml` for working TOML forms of `nav`, `extra_css`/`extra_javascript`,
  `[project.markdown_extensions.<name>]`, `[[project.theme.palette]]` with `toggle.*`, and `features`.

### Publishing to GitHub Pages
- Repo setting: Pages source must be **GitHub Actions** (not the `gh-pages` branch).
- Official workflow from the docs page is below. The action versions were checked against the
  GitHub tags on 2026-12-15. This repo's `docs.yml` uses `astral-sh/setup-uv@v7` + `uv sync --locked`
  instead of setup-python + pip.
  ```yaml
  name: Documentation
  on:
    push:
      branches: [main]
  permissions:
    contents: read
    pages: write
    id-token: write
  jobs:
    deploy:
      environment:
        name: github-pages
        url: ${{ steps.deployment.outputs.page_url }}
      runs-on: ubuntu-latest
      steps:
        - uses: actions/configure-pages@v6
        - uses: actions/checkout@v7
        - uses: actions/setup-python@v6
          with:
            python-version: 3.x
        - run: pip install zensical
        - run: zensical build --clean
        - uses: actions/upload-pages-artifact@v5
          with:
            path: site
        - uses: actions/deploy-pages@v5
          id: deployment
  ```
- The docs advise against CI caches for now.
- This repo keeps the `build-zip:` skip condition and adds `workflow_dispatch` + a `pages` concurrency group.

### Install
- `pip install zensical` (venv recommended), or `uv add --dev zensical`. The uv symlink link mode is not supported.

## Still to look up
- [ ] Zensical GitHub issues/roadmap for i18n (a native solution could replace `build_docs.py`)
- [ ] Does the language picker support staying on the current page (like `material_alternate` did)?
- [x] `modern` variant: switched, and the scripts and CSS work unchanged.
- [ ] Optional polish for `modern`: rounded corners on the config inputs in `extra.css` to match its style.
- [x] Search: built in, on by default (checked in the Zensical source).
- [x] `tables`, `attr_list`: work (checked by a build).
- [x] CLI `-f <config>`: exists. `build_docs.py` uses it for each language.
- [x] TOML nav and palette syntax: working, see `zensical.toml`.

## Sources
- https://zensical.org/compatibility/
- https://zensical.org/compatibility/mkdocs/migration/
- https://zensical.org/docs/setup/language/
- https://zensical.org/docs/setup/basics/
- https://zensical.org/docs/publish-your-site/
- https://zensical.org/docs/get-started/
- https://squidfunk.github.io/mkdocs-material/blog/2025/11/05/zensical/
- Unreachable during research (404): https://zensical.org/compatibility/mkdocs/plugins/,
  https://zensical.org/compatibility/markdown/python-markdown-extensions/, https://zensical.org/usage/cli/,
  https://zensical.org/community/faqs/

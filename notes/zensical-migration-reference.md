# Zensical migration – reference

Gathered 2026-12-15. Zensical is changing quickly, so re-check the facts below before relying on them.
See also: [i18n-structure.md](i18n-structure.md).

## Current state of this repo (starting point)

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
- Still to look up: TOML form of `nav`, `extra_css`/`extra_javascript`, `markdown_extensions`, palette, features.

### Publishing to GitHub Pages
- Repo setting: Pages source must be **GitHub Actions** (not the `gh-pages` branch).
- Official workflow, as summarised from the docs page (check action versions on the page):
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
- For this repo: keep the `build-zip:` skip condition, and add the per-language merge and build step
  from the i18n note before `upload-pages-artifact`.

### Install
- `pip install zensical` (venv recommended), or `uv add --dev zensical`. The uv symlink link mode is not supported.

## Suggested migration order (from the official migration guide's approach)
1. Install Zensical locally and run `zensical build` / `zensical serve` against the current config. Compare the output.
2. Restructure the content to `docs/` + `docs_i18n/<lang>/` and write the CI merge/build script.
3. Replace `docs.yml` with the Pages workflow and switch the repo Pages source to GitHub Actions.
4. Remove `mkdocs-static-i18n` and old pins. Optionally convert to `zensical.toml`.

## Still to look up
- [ ] Plugin compatibility list: does built-in `search` work as-is? (the plugins page returned 404)
- [ ] Python Markdown extensions list: confirm `tables`, `attr_list` (the page returned 404)
- [ ] CLI reference: `zensical build -f <config>` for per-language configs? (the page returned 404)
- [ ] Navigation page (`/setup/navigation/`): `navigation.indexes` support, TOML nav syntax
- [ ] Colors/palette page: palette toggle syntax
- [ ] FAQ (the page returned 404)
- [ ] Zensical GitHub issues/roadmap for i18n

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

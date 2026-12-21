"""
Build the multilingual site with Zensical.

Zensical builds one language per run, so every language is built separately:

- the default language (English) is built from `docs/` into the site root,
- every other language is built from `docs/` overlaid with `docs_i18n/<code>/`
  into `site/<code>/`. Files missing in `docs_i18n/<code>/` fall back to English.

Languages, their display names and nav title translations live in
`docs_i18n/languages.toml`. See `notes/i18n.md` for the rationale.

Usage:
    uv run python build_docs.py [--strict] [--serve [--port PORT]] [LANG ...]
"""
import argparse
import copy
import shutil
import subprocess
import sys
import tomllib
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
from urllib.parse import urlsplit

import tomli_w

ROOT = Path(__file__).resolve().parent
BASE_CONFIG = ROOT / "zensical.toml"
I18N_DIR = ROOT / "docs_i18n"
LANGUAGES_FILE = I18N_DIR / "languages.toml"
STAGING_DIR = ROOT / "build" / "i18n"
# Zensical's default, also used by `zensical serve`
PRIVACY_CACHE_DIR = ".cache/plugin/privacy"

IGNORE = shutil.ignore_patterns(".*")
# Language flags of the picker, `flag = "<name>"` in languages.toml is docs/<FLAGS_DIR>/<name>.svg
FLAGS_DIR = "assets/images/flags"


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("langs", nargs="*", help="only build these languages (default: all)")
    parser.add_argument("--strict", action="store_true", help="abort the build on warnings")
    parser.add_argument("--serve", action="store_true", help="serve the site locally after the build (no live reload)")
    parser.add_argument("--port", type=int, default=8080, help="port for --serve (default: %(default)s)")
    args = parser.parse_args()

    base = load_toml(BASE_CONFIG)["project"]
    i18n = load_toml(LANGUAGES_FILE)
    default_lang = i18n["default"]
    languages: dict[str, dict] = i18n["languages"]
    validate_languages(base, default_lang, languages)

    selected = args.langs or list(languages)
    unknown = sorted(set(selected) - set(languages))
    if unknown:
        sys.exit(f"Unknown language(s): {', '.join(unknown)}")

    docs_dir = ROOT / base.get("docs_dir", "docs")
    site_dir = ROOT / base.get("site_dir", "site")
    alternate = build_alternate(base, default_lang, languages)

    if STAGING_DIR.exists():
        shutil.rmtree(STAGING_DIR)
    if site_dir.exists():
        shutil.rmtree(site_dir)

    for lang in selected:
        stage = STAGING_DIR / lang
        stage_docs = stage / "docs"
        shutil.copytree(docs_dir, stage_docs, ignore=IGNORE)

        if lang != default_lang:
            report_coverage(lang, docs_dir, I18N_DIR / lang)
            report_text_coverage(lang, list(languages), macros_module_paths(base))
            if (I18N_DIR / lang).is_dir():
                shutil.copytree(I18N_DIR / lang, stage_docs, ignore=IGNORE, dirs_exist_ok=True)

        # Zensical loads the macros module from the project root, which is the stage folder here
        for path in macros_module_paths(base):
            if path.is_dir():
                shutil.copytree(path, stage / path.name, ignore=shutil.ignore_patterns(".*", "__pycache__"))
            else:
                shutil.copy2(path, stage)

        config = make_config(base, lang, default_lang, languages[lang], alternate)
        # Only pages written in this language: English fallback pages keep their English title
        own_pages = docs_dir if lang == default_lang else I18N_DIR / lang
        mismatches = check_nav_titles(lang, config.get("nav", []), stage_docs, own_pages, base["site_name"])
        if mismatches and args.strict:
            sys.exit(f"[{lang}] nav titles don't match the page titles, see above")

        config_path = stage / "zensical.toml"
        config_path.write_bytes(tomli_w.dumps({"project": config}).encode("utf-8"))

        print(f"--- Building '{lang}' ---", flush=True)
        cmd = [sys.executable, "-m", "zensical", "build", "--clean", "-f", str(config_path)]
        if args.strict:
            cmd.append("--strict")
        subprocess.run(cmd, cwd=stage, check=True)

        target = site_dir if lang == default_lang else site_dir / lang
        shutil.copytree(stage / "site", target, dirs_exist_ok=True)

    print(f"Site written to {site_dir.relative_to(ROOT).as_posix()}/")

    if args.serve:
        serve(site_dir, get_base_path(base), args.port)


def load_toml(path: Path) -> dict:
    with path.open("rb") as file:
        return tomllib.load(file)


def validate_languages(base: dict, default_lang: str, languages: dict[str, dict]) -> None:
    """Catch configuration mistakes early, before anything gets built."""
    if default_lang not in languages:
        sys.exit(f"Default language '{default_lang}' is missing in {LANGUAGES_FILE.name}")

    base_lang = base.get("theme", {}).get("language", default_lang)
    if base_lang != default_lang:
        sys.exit(f"zensical.toml theme.language is '{base_lang}', but the default language is '{default_lang}'")

    if (I18N_DIR / default_lang).exists():
        sys.exit(f"docs_i18n/{default_lang}/ must not exist, the default language lives in docs/")

    folders = {p.name for p in I18N_DIR.iterdir() if p.is_dir()}
    undeclared = sorted(folders - set(languages))
    if undeclared:
        sys.exit(f"Folders without an entry in {LANGUAGES_FILE.name}: {', '.join(undeclared)}")

    # Non-default languages are written to site/<code>/, so the docs must not use those names.
    docs_dir = ROOT / base.get("docs_dir", "docs")
    for lang in languages:
        if lang != default_lang and (docs_dir / lang).exists():
            sys.exit(f"docs/{lang} clashes with the output folder of language '{lang}'")

    for lang, info in languages.items():
        flag = info.get("flag")
        if flag and not (docs_dir / FLAGS_DIR / f"{flag}.svg").exists():
            sys.exit(f"Flag of language '{lang}' is missing: docs/{FLAGS_DIR}/{flag}.svg")


def macros_module_paths(base: dict) -> list[Path]:
    """The local macros module (`<name>.py` or `<name>/` package folder), if the macros plugin is used."""
    macros = base.get("plugins", {}).get("macros")
    if macros is None:
        return []
    name = macros.get("module_name", "main")
    return [path for path in (ROOT / f"{name}.py", ROOT / name) if path.exists()]


def get_base_path(base: dict) -> str:
    """URL path the site is published under, with a trailing slash, e.g. `/Gothic-Stash/`."""
    return urlsplit(base["site_url"]).path.rstrip("/") + "/"


def build_alternate(base: dict, default_lang: str, languages: dict[str, dict]) -> list[dict]:
    """Language selector entries, shared by all builds."""
    base_path = get_base_path(base)
    return [
        {
            "name": info["name"],
            "link": base_path if lang == default_lang else f"{base_path}{lang}/",
            "lang": lang,
            # Picker icon, relative to the docs folder (overrides/partials/alternate.html)
            **({"flag": f"{FLAGS_DIR}/{info['flag']}.svg"} if info.get("flag") else {}),
        }
        for lang, info in languages.items()
    ]


def make_config(base: dict, lang: str, default_lang: str, info: dict, alternate: list[dict]) -> dict:
    """Derive the config for one language from the base config."""
    config = copy.deepcopy(base)
    config["docs_dir"] = "docs"
    config["site_dir"] = "site"
    theme = config.setdefault("theme", {})
    theme["language"] = lang
    # The build runs in the stage folder, point at the project's template overrides
    if "custom_dir" in theme:
        theme["custom_dir"] = (ROOT / theme["custom_dir"]).as_posix()
    config.setdefault("extra", {})["alternate"] = alternate
    if lang != default_lang:
        config["site_url"] = base["site_url"].rstrip("/") + f"/{lang}/"
    if "nav" in config:
        config["nav"] = translate_nav(config["nav"], info.get("nav", {}))

    # Relative cache paths resolve against the stage folder, so every language would download
    # the same external assets again. Share the cache of the project root instead.
    privacy = config.get("plugins", {}).get("privacy")
    if privacy is not None:
        privacy["cache_dir"] = (ROOT / privacy.get("cache_dir", PRIVACY_CACHE_DIR)).as_posix()
    return config


def translate_nav(nav, titles: dict[str, str]):
    """Replace nav titles using the translation table, keeping English as fallback."""
    if isinstance(nav, list):
        return [translate_nav(item, titles) for item in nav]
    if isinstance(nav, dict):
        return {titles.get(title, title): translate_nav(value, titles) for title, value in nav.items()}
    return nav


def report_coverage(lang: str, docs_dir: Path, lang_dir: Path) -> None:
    """Print which pages fall back to English, and translations without an English original."""
    base_pages = {p.relative_to(docs_dir) for p in docs_dir.rglob("*.md")}
    lang_pages = {p.relative_to(lang_dir) for p in lang_dir.rglob("*.md")} if lang_dir.is_dir() else set()

    fallback = sorted(base_pages - lang_pages)
    orphans = sorted(lang_pages - base_pages)
    print(f"[{lang}] translated {len(base_pages & lang_pages)}/{len(base_pages)} pages")
    for page in fallback:
        print(f"[{lang}]   English fallback: {page.as_posix()}")
    for page in orphans:
        print(f"[{lang}]   No English original: {page.as_posix()}")


def report_text_coverage(lang: str, all_langs: list[str], macros_paths: list[Path]) -> None:
    """
    Texts of the macro data (e.g. custom_config.toml labels and tooltips) without a translation.
    A text is any table with a string entry per language code. Usually one is the default language,
    but e.g. zUtilities field descriptions only have translations, English is the template comment.
    """
    def walk(node, path: str):
        if isinstance(node, dict):
            if any(isinstance(node.get(code), str) for code in all_langs):
                yield path, lang in node
            for key, value in node.items():
                yield from walk(value, f"{path}.{key}" if path else key)
        elif isinstance(node, list):
            for i, value in enumerate(node):
                yield from walk(value, f"{path}[{i}]")

    for folder in (path for path in macros_paths if path.is_dir()):
        for toml in sorted(folder.glob("*.toml")):
            texts = list(walk(load_toml(toml), ""))
            missing = [path for path, translated in texts if not translated]
            name = toml.relative_to(ROOT).as_posix()
            print(f"[{lang}] {name}: translated {len(texts) - len(missing)}/{len(texts)} texts")
            if missing and len(missing) < len(texts):
                for path in missing:
                    print(f"[{lang}]   English fallback: {path}")


def page_title(path: Path) -> str | None:
    """The `# Title` of a Markdown page, after the front matter."""
    lines = path.read_text(encoding="utf-8").splitlines()
    if lines and lines[0].strip() == "---":
        lines = lines[lines.index("---", 1) + 1:] if "---" in lines[1:] else lines
    return next((line[2:].strip() for line in lines if line.startswith("# ")), None)


def check_nav_titles(lang: str, nav, docs_dir: Path, own_pages: Path, site_name: str) -> list[str]:
    """
    Translated nav titles should match the titles of the pages they link to.
    Checks the pages in own_pages only, and skips pages titled with the site name (the home page).
    """
    mismatches = []

    def walk(items):
        for item in items if isinstance(items, list) else [items]:
            if not isinstance(item, dict):
                continue
            for title, target in item.items():
                if isinstance(target, str):
                    page = docs_dir / target
                    heading = page_title(page) if (own_pages / target).exists() else None
                    if heading and heading != site_name and heading != title:
                        mismatches.append(f"[{lang}] nav title '{title}' != page title '{heading}' ({target})")
                else:
                    walk(target)

    walk(nav)
    for line in mismatches:
        print(line)
    return mismatches


def serve(site_dir: Path, base_path: str, port: int) -> None:
    """Serve the built site under the same path as the published one, so absolute links work."""

    class Handler(SimpleHTTPRequestHandler):
        def __init__(self, *args, **kwargs):
            super().__init__(*args, directory=str(site_dir), **kwargs)

        def send_head(self):
            # Shared by GET and HEAD
            path = urlsplit(self.path).path
            if path in ("/", base_path.rstrip("/")) and path != base_path:
                self.send_response(302)
                self.send_header("Location", base_path)
                self.send_header("Content-Length", "0")
                self.end_headers()
                return None
            if not path.startswith(base_path):
                self.send_error(404, f"Not under {base_path}")
                return None
            return super().send_head()

        def translate_path(self, path):
            # Only strip the prefix here: redirects to add a trailing slash are based on self.path
            return super().translate_path("/" + path.removeprefix(base_path))

    with ThreadingHTTPServer(("127.0.0.1", port), Handler) as server:
        print(f"Serving at http://localhost:{port}{base_path} (Ctrl+C to stop)", flush=True)
        try:
            server.serve_forever()
        except KeyboardInterrupt:
            pass


if __name__ == "__main__":
    main()

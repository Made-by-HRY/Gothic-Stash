"""
Build the multilingual site with Zensical.

Zensical builds one language per run, so every language is built separately:

- the default language (English) is built from `docs/` into the site root,
- every other language is built from `docs/` overlaid with `docs_i18n/<code>/`
  into `site/<code>/`. Files missing in `docs_i18n/<code>/` fall back to English.

Languages, their display names and nav title translations live in
`docs_i18n/languages.toml`. See `notes/i18n-structure.md` for the rationale.

Usage:
    uv run python build_docs.py [--strict] [LANG ...]
"""
import argparse
import copy
import shutil
import subprocess
import sys
import tomllib
from pathlib import Path
from urllib.parse import urlsplit

import tomli_w

ROOT = Path(__file__).resolve().parent
BASE_CONFIG = ROOT / "zensical.toml"
I18N_DIR = ROOT / "docs_i18n"
LANGUAGES_FILE = I18N_DIR / "languages.toml"
STAGING_DIR = ROOT / "build" / "i18n"

IGNORE = shutil.ignore_patterns(".*")


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("langs", nargs="*", help="only build these languages (default: all)")
    parser.add_argument("--strict", action="store_true", help="abort the build on warnings")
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
            if (I18N_DIR / lang).is_dir():
                shutil.copytree(I18N_DIR / lang, stage_docs, ignore=IGNORE, dirs_exist_ok=True)

        # Zensical loads the macros module from the project root, which is the stage folder here
        for path in macros_module_paths(base):
            if path.is_dir():
                shutil.copytree(path, stage / path.name, ignore=shutil.ignore_patterns(".*", "__pycache__"))
            else:
                shutil.copy2(path, stage)

        config = make_config(base, lang, default_lang, languages[lang], alternate)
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


def macros_module_paths(base: dict) -> list[Path]:
    """The local macros module (`<name>.py` or `<name>/` package folder), if the macros plugin is used."""
    macros = base.get("plugins", {}).get("macros")
    if macros is None:
        return []
    name = macros.get("module_name", "main")
    return [path for path in (ROOT / f"{name}.py", ROOT / name) if path.exists()]


def build_alternate(base: dict, default_lang: str, languages: dict[str, dict]) -> list[dict]:
    """Language selector entries, shared by all builds."""
    base_path = urlsplit(base["site_url"]).path.rstrip("/") + "/"
    return [
        {
            "name": info["name"],
            "link": base_path if lang == default_lang else f"{base_path}{lang}/",
            "lang": lang,
        }
        for lang, info in languages.items()
    ]


def make_config(base: dict, lang: str, default_lang: str, info: dict, alternate: list[dict]) -> dict:
    """Derive the config for one language from the base config."""
    config = copy.deepcopy(base)
    config["docs_dir"] = "docs"
    config["site_dir"] = "site"
    config.setdefault("theme", {})["language"] = lang
    config.setdefault("extra", {})["alternate"] = alternate
    if lang != default_lang:
        config["site_url"] = base["site_url"].rstrip("/") + f"/{lang}/"
    if "nav" in config:
        config["nav"] = translate_nav(config["nav"], info.get("nav", {}))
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


if __name__ == "__main__":
    main()

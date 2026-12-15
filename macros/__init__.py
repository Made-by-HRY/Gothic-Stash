"""
Macros for Markdown pages, used by Zensical's built-in macros plugin (see zensical.toml).

Only pages with `render_macros: true` in their front matter are rendered.
Data (labels, script tags) lives in the TOML files next to this module.
Zensical loads this module as a single file, so it can't use relative imports.
"""
import html
import re
import tomllib
from pathlib import Path

DATA_DIR = Path(__file__).parent
DEFAULT_LANGUAGE = "en"  # keep in sync with docs_i18n/languages.toml
ROW_PATTERN = re.compile(r"^[A-Za-z][A-Za-z0-9_]*(:[A-Za-z][A-Za-z0-9_]*)?$")


def define_env(env):
    language = (env.conf.get("theme") or {}).get("language") or DEFAULT_LANGUAGE
    custom_config = _load_toml("custom_config.toml")

    @env.macro
    def settings_table(*rows: str) -> str:
        """
        Markdown table of setting controls for archolos/custom_config.md.

        Each row is a setting ID from archolos_custom_config/settings.js, or "<setting>:<control>"
        to pick a specific control. Labels come from custom_config.toml in the build language,
        falling back to English. A table without any labels is a single centered column.
        """
        cells = [(_label(custom_config["labels"], row, language), _placeholder(row)) for row in rows]
        if any(label for label, _ in cells):
            lines = ["| | |", "|:--|--:|"]
            lines += [f"| {_escape_cell(label or '')} | {placeholder} |" for label, placeholder in cells]
        else:
            lines = ["| |", "|:-:|"]
            lines += [f"| {placeholder} |" for _, placeholder in cells]
        return "\n".join(lines)

    @env.macro
    def custom_config_scripts() -> str:
        """Script tags of the custom config page, shared by all languages."""
        tags = []
        for attributes in custom_config["scripts"]:
            rendered = " ".join(f'{name}="{html.escape(str(value))}"' for name, value in attributes.items())
            tags.append(f"<script {rendered}></script>")
        return "\n".join(tags)


def _load_toml(name: str) -> dict:
    with (DATA_DIR / name).open("rb") as file:
        return tomllib.load(file)


def _label(labels: dict, row: str, language: str) -> str | None:
    texts = labels.get(row, {})
    return texts.get(language) or texts.get(DEFAULT_LANGUAGE)


def _placeholder(row: str) -> str:
    if not ROW_PATTERN.match(row):
        raise ValueError(f"Invalid settings table row '{row}', expected 'setting' or 'setting:control'")
    setting, _, control = row.partition(":")
    attributes = f'data-setting="{setting}"'
    if control:
        attributes += f' data-control="{control}"'
    return f"[](){{ {attributes} }}"


def _escape_cell(text: str) -> str:
    return text.replace("|", "\\|")

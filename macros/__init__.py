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
PLUGIN_TEMPLATES_DIR = "assets/sources/archolos_plugins"  # relative to docs_dir
ROW_PATTERN = re.compile(r"^[A-Za-z][A-Za-z0-9_]*(:[A-Za-z][A-Za-z0-9_]*)?$")


def define_env(env):
    language = (env.conf.get("theme") or {}).get("language") or DEFAULT_LANGUAGE
    custom_config = _load_toml("custom_config.toml")

    @env.macro
    def settings_table(*rows: str, select_all: bool = False) -> str:
        """
        Markdown table of setting controls for archolos/custom_config.md.

        Each row is a setting ID from archolos_custom_config/settings.js, or "<setting>:<control>"
        to pick a specific control. Labels come from custom_config.toml in the build language,
        falling back to English. A table without any labels is a single centered column.
        `select_all=True` puts a button above the table that ticks or unticks all rows (checkboxes only).
        """
        lines = settings_lines(rows)
        if select_all:
            lines = [select_all_button(rows), "", *lines]
        return "\n".join(lines)

    @env.macro
    def settings_details(details_id: str, *rows: str) -> str:
        """
        settings_table() in a collapsible block, shown only while a setting is ticked, like the plugin tables.
        [details.<id>] in custom_config.toml has the toggling `setting` and the `title` per language.
        """
        details = custom_config["details"][details_id]
        title = details["title"].get(language) or details["title"][DEFAULT_LANGUAGE]
        return "\n".join(_toggled_details(details["setting"], title, settings_lines(rows)))

    def select_all_button(rows: tuple[str, ...]) -> str:
        """Button toggling the settings of all rows, see bindSelectAll() in main.js."""
        select, deselect = (html.escape(_label(custom_config["select_all"], name, language)) for name in ("select", "deselect"))
        settings = " ".join(row.partition(":")[0] for row in rows)
        return (
            f'<button type="button" class="md-button select-all-button" data-select-all="{settings}"'
            f' data-deselect-label="{deselect}">{select}</button>'
        )

    def settings_lines(rows: tuple[str, ...]) -> list[str]:
        notes = []

        def marker(row: str) -> str:
            note = _label(custom_config.get("notes", {}), row, language)
            if not note:
                return ""
            notes.append(note)
            icon = custom_config["notes"][row].get("icon")
            return f" {icon} ({len(notes)})" if icon else f" ({len(notes)})"

        cells = [(_label(custom_config["labels"], row, language), _placeholder(row), marker(row)) for row in rows]
        if any(label for label, _, _ in cells):
            lines = ["| | |", "|:--|--:|"]
            lines += [f"| {_escape_cell(label or '')}{mark} | {placeholder} |" for label, placeholder, mark in cells]
        else:
            lines = ["| |", "|:-:|"]
            lines += [f"| {placeholder}{mark} |" for _, placeholder, mark in cells]
        if notes:
            lines = _annotated(lines, notes)
        return lines

    @env.macro
    def plugin_fields_table(plugin_id: str) -> str:
        """
        Collapsible table with every field of a Union plugin section, for archolos/custom_config.md.

        Fields, defaults and descriptions come from the plugin's section template (its `; ...` comments),
        [plugins.<id>.fields.<Key>] in custom_config.toml can set the control and the description per language,
        hide the field (`hidden = true`), so it keeps the template value, or set a page default
        (`default`, INI text) that differs from the template.
        Descriptions are Zensical annotations. The block is hidden until the plugin's checkbox is ticked.
        """
        plugin = custom_config["plugins"][plugin_id]
        template = Path(env.conf["docs_dir"]) / PLUGIN_TEMPLATES_DIR / plugin["template"]
        section, fields = _parse_plugin_template(template.read_bytes().decode("cp1250"))
        overrides = plugin.get("fields", {})
        if unknown := set(overrides) - {key for key, _ in fields}:
            raise ValueError(f"{plugin_id}: custom_config.toml has fields that aren't in {template.name}: {sorted(unknown)}")

        rows, notes = [], []
        for key, comments in fields:
            override = overrides.get(key, {})
            if override.get("hidden"):
                continue
            description = override.get(language) or override.get(DEFAULT_LANGUAGE) or _comment_description(comments)
            control, options = _field_control(comments, override.get("control"))
            # The dropdown shows the plugin's English option names, a translated description explains
            # each one and keeps the English name as reference, e.g. "0 – aus (Disabled)"
            if options and language != DEFAULT_LANGUAGE and override.get(language):
                if missing := [label for _, label in options if label not in description]:
                    raise ValueError(f"{plugin_id}: the '{language}' description of {key} doesn't name the options {missing}")
            marker = ""
            if description:
                notes.append(description)
                marker = f" ({len(notes)})"
            attributes = f'data-ini-field="{section}/{key}" data-control="{control}"'
            if options:
                encoded = ";".join(f"{value}={label}" for value, label in options)
                if re.search(r'["{}|]', encoded):
                    raise ValueError(f"{plugin_id}: {key} has options that can't be put in an attribute: {encoded}")
                attributes += f' data-options="{encoded}"'
            if "default" in override:
                default = str(override["default"])
                if re.search(r'["{}|]', default):
                    raise ValueError(f"{plugin_id}: {key} has a default that can't be put in an attribute: {default}")
                attributes += f' data-default="{default}"'
            rows.append(f"| `{key}`{marker} | [](){{ {attributes} }} |")

        title = plugin["title"].get(language) or plugin["title"][DEFAULT_LANGUAGE]
        table = _annotated(["| | |", "|:--|--:|", *rows], [_escape_note(note) for note in notes])
        return "\n".join(_toggled_details(plugin["setting"], title, table))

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


def _annotated(block: list[str], notes: list[str]) -> list[str]:
    """
    Wrap Markdown lines in an annotation block: `(n)` markers in the block show notes[n-1] as tooltips.
    Tables can't take attr_list classes, hence the md_in_html div. Table cell tooltips need the
    `.annotate td` fix in docs/assets/stylesheets/extra.css.
    """
    return [
        '<div class="annotate" markdown>',
        "",
        *block,
        "",
        "</div>",
        "",
        *(f"{i}. {note}" for i, note in enumerate(notes, 1)),
    ]


def _toggled_details(setting: str, title: str, block: list[str]) -> list[str]:
    """
    Collapsible block, hidden while `setting` is falsy (data-visible-if, see main.js).
    Plain <details> (what `??? abstract` renders) instead of `???`: md_in_html blocks don't nest
    reliably inside the indented `???` content, the annotation list would end up as a code block.
    Open by default: it only shows once its setting is ticked, and then hints at what can be set.
    """
    return [
        f'<div data-visible-if="{setting}" hidden markdown>',
        '<details class="abstract" open markdown>',
        f"<summary>{html.escape(title)}</summary>",
        *block,
        "",
        "</details>",
        "</div>",
    ]


def _escape_note(text: str) -> str:
    """Annotation text: keep INI syntax like *grass* or 'R|G|B' literal."""
    return re.sub(r"([*_\[\]<>])", r"\\\1", text)


def _parse_plugin_template(text: str) -> tuple[str, list[tuple[str, list[str]]]]:
    """Section name and [(key, comment lines)] of a plugin section template (one section per file)."""
    section, fields = None, []
    for line in text.splitlines():
        if header := re.match(r"^\s*\[([^\]]+)\]", line):
            if section:
                raise ValueError(f"Plugin template has more than one section: {section}, {header[1]}")
            section = header[1].strip()
        elif comment := re.match(r"^\s*;\s*(?:\.\.\.\s*)?(.*)$", line):
            if fields:
                fields[-1][1].append(comment[1].strip())
        elif key := re.match(r"^\s*([^;=\s][^=]*?)\s*=", line):
            fields.append((key[1], []))
    if not section:
        raise ValueError("Plugin template has no section")
    return section, fields


FIELD_MODES = re.compile(r"\((\d+)\)\s*-\s*'([^']+)'")
FIELD_MODE_LINE = re.compile(r"^(\d+)\s*-\s*(.+)$")


def _field_options(comments: list[str]) -> list[tuple[str, str]]:
    options = [match for line in comments for match in FIELD_MODES.findall(line)]
    options += [match.groups() for line in comments if (match := FIELD_MODE_LINE.match(line))]
    return options


def _field_control(comments: list[str], forced: str | None) -> tuple[str, list[tuple[str, str]]]:
    """checkbox for `enables (1) or disables (0)`, select for listed modes, otherwise text."""
    options = _field_options(comments)
    if forced:
        return forced, options if forced == "select" else []
    if any("enables (1) or disables (0)" in line for line in comments):
        return "checkbox", []
    if options:
        return "select", options
    return "text", []


def _comment_description(comments: list[str]) -> str:
    """Comment lines without the mode list lines (they're the select options)."""
    lines = [line for line in comments if line and not FIELD_MODE_LINE.match(line)]
    # Each comment line is a sentence of its own
    sentences = [line[0].upper() + line[1:] + ("" if line[-1] in ".!?:" else ".") for line in lines]
    return " ".join(sentences)

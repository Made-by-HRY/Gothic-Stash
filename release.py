"""
Script that creates all the artifacts for the GitHub release.

The full download is built once per language variant: the base files in docs/assets/sources/archolos/
with the fixed values from docs/assets/sources/archolos_variants.json (the same file the custom config page uses).
"""
import json
import os
import re
import zipfile

from tests.pre_build import SOURCES_DIR, VARIANTS_FILE, ZIP_ARTIFACTS


def main():
    """Creates all the artifacts for the GitHub release."""
    create_zip_artifacts(artifacts=ZIP_ARTIFACTS, variants=load_variants())


def load_variants() -> dict:
    with open(VARIANTS_FILE, encoding="utf-8") as file:
        return json.load(file)["variants"]


SECTION_HEADER = re.compile(rb"^[ \t]*\[([^\]]+)\]")


def split_sections(data: bytes) -> list[tuple[str | None, list[bytes]]]:
    """Lines before the first section (name None), then one block per `[SECTION]` (upper-cased name)."""
    blocks: list[tuple[str | None, list[bytes]]] = [(None, [])]
    for line in data.split(b"\n"):
        if header := SECTION_HEADER.match(line):
            blocks.append((header[1].strip().decode("latin-1").upper(), []))
        blocks[-1][1].append(line)
    return blocks


def patch_ini(data: bytes, values: dict[str, dict[str, str]]) -> bytes:
    """
    Replace `Key=...` lines, every section only with its own values ({ SECTION: { Key: value } }),
    like patchIni() in the page JS (ini.js). Case-insensitive, other bytes (line endings, encoding) are kept.
    """
    by_section = {section.upper(): section_values for section, section_values in values.items()}
    blocks = split_sections(data)
    for name, lines in blocks:
        for key, value in by_section.get(name, {}).items():
            pattern = re.compile(rb"^[ \t]*" + re.escape(key.encode("ascii")) + rb"[ \t]*=[^\r\n]*", re.IGNORECASE)
            replacement = f"{key}={value}".encode("cp1250")
            hits = [i for i, line in enumerate(lines) if pattern.match(line)]
            if not hits:
                raise ValueError(f"[{name}] {key} not found")
            for i in hits:
                lines[i] = pattern.sub(lambda _: replacement, lines[i])
    found = {name for name, _ in blocks}
    if missing := set(by_section) - found:
        raise ValueError(f"Sections not found: {sorted(missing)}")
    return b"\n".join(line for _, lines in blocks for line in lines)


def create_zip_artifacts(*, artifacts: list[dict], variants: dict):
    """Create zip artifacts for the GitHub release."""
    for artifact in artifacts:
        overrides = variants[artifact["variant"]]["ini"] if artifact.get("variant") else {}
        with zipfile.ZipFile(artifact["name"], "w", compression=zipfile.ZIP_DEFLATED) as zip_file:
            for path in artifact["paths"]:
                root_name = os.path.basename(path)
                if root_name == "*":
                    path = os.path.dirname(path)

                for root, _, files in os.walk(path):
                    for file in files:
                        filename = os.path.join(root, file)
                        rel_filename = os.path.relpath(filename, start=path)
                        if root_name != "*":
                            rel_filename = os.path.join(root_name, rel_filename)

                        # Variant keys are relative to the archolos/ sources root, like the paths in the page's ZIP
                        source_key = os.path.relpath(filename, os.path.join(SOURCES_DIR, "archolos")).replace(os.sep, "/")
                        with open(filename, "rb") as source:
                            data = source.read()
                        if source_key in overrides:
                            data = patch_ini(data, overrides[source_key])
                        zip_file.writestr(rel_filename.replace(os.sep, "/"), data)


if __name__ == "__main__":
    main()

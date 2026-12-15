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


def patch_ini(data: bytes, values: dict[str, str]) -> bytes:
    """Replace the value of `Key=...` lines (case-insensitive), like patchIni() in the page JS. Other bytes are kept."""
    for key, value in values.items():
        pattern = re.compile(rb"^[ \t]*" + re.escape(key.encode("ascii")) + rb"=[^\r\n]*", re.IGNORECASE | re.MULTILINE)
        data, count = pattern.subn(f"{key}={value}".encode("ascii"), data)
        if not count:
            raise ValueError(f"Key '{key}' not found")
    return data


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

"""
Reads the newest section of CHANGELOG.md for the GitHub release (.github/workflows/main.yml).

Usage: python changelog.py NOTES_FILE

Writes the text of the section to NOTES_FILE and prints `tag=<version>`, a line for $GITHUB_OUTPUT.
Fails when the heading isn't a version, or when the section has no text.
"""
import datetime
import re
import sys
from pathlib import Path

CHANGELOG_FILE = Path(__file__).parent / "CHANGELOG.md"
VERSION = re.compile(r"(\d{4})\.(\d{2})\.(\d{2})\.([1-9]\d*)")


def main():
    if len(sys.argv) != 2:
        sys.exit(__doc__)
    try:
        version, notes = newest_section(CHANGELOG_FILE.read_text(encoding="utf-8"))
    except ValueError as error:
        sys.exit(f"CHANGELOG.md: {error}")
    Path(sys.argv[1]).write_text(notes, encoding="utf-8", newline="\n")
    print(f"tag={version}")


def newest_section(text: str) -> tuple[str, str]:
    """Version and text of the first `## ` section, up to the next one."""
    sections = re.split(r"^## +", text.replace("\r\n", "\n"), flags=re.MULTILINE)[1:]
    if not sections:
        raise ValueError("no `## ` section found")
    heading, _, body = sections[0].partition("\n")
    heading, body = heading.strip(), body.strip()
    if not is_version(heading):
        example = f"{datetime.datetime.now(datetime.UTC):%Y.%m.%d}.1"
        raise ValueError(f"the newest section is '{heading}', but its heading must be the version to release, e.g. '{example}'")
    if not body:
        raise ValueError(f"the section {heading} has no text")
    return heading, body + "\n"


def is_version(text: str) -> bool:
    """`YYYY.MM.DD.N` with a real date."""
    match = VERSION.fullmatch(text)
    if not match:
        return False
    try:
        datetime.date(*map(int, match.groups()[:3]))
    except ValueError:
        return False
    return True


if __name__ == "__main__":
    main()

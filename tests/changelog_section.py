"""
Test suite for changelog.py. Run from the project root: python -m unittest tests/changelog_section.py
"""
import unittest

from changelog import CHANGELOG_FILE, is_version, newest_section


class ChangelogTest(unittest.TestCase):
    """
    ChangelogTest TestCase Class
    """

    def test_first_section_only(self) -> None:
        """
        The text goes up to the next version, with its own subheadings, without the introduction
        """
        text = "# Changelog\n\nIntro\n\n## 2026.12.26.2\n\n### Page\n\n- New\n\n## 2026.12.26.1\n\n- Old\n"
        self.assertEqual(newest_section(text), ("2026.12.26.2", "### Page\n\n- New\n"))
        self.assertEqual(newest_section(text.replace("\n", "\r\n")), ("2026.12.26.2", "### Page\n\n- New\n"))

    def test_incomplete_sections(self) -> None:
        """
        A section without a version or text can't be released, instead of falling back to an older one
        """
        old = "\n\n## 2026.12.21.1\n\n- Old\n"
        for text, message in {
            "# Changelog\n": "no `## ` section",
            f"## Unreleased\n\n- New{old}": "'Unreleased'",
            f"## 2026.12.26.1{old}": "no text",
        }.items():
            with self.assertRaisesRegex(ValueError, message):
                newest_section(text)

    def test_versions(self) -> None:
        for version in ("2026.12.26.1", "2026.01.02.10"):
            self.assertTrue(is_version(version), msg=version)
        for version in ("2026.12.26", "2026.12.26.0", "2026.13.01.1", "2026.1.2.1", "v2026.12.26.1", "2026.12.26.1 FPS"):
            self.assertFalse(is_version(version), msg=version)

    def test_changelog_file(self) -> None:
        """
        The newest section of the real file can be released
        """
        newest_section(CHANGELOG_FILE.read_text(encoding="utf-8"))


if __name__ == "__main__":
    unittest.main()

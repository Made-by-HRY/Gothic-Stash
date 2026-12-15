"""
Test suite for Post-Build Tests
"""
import json
import os
import unittest
import zipfile

try:
    from pre_build import VARIANTS_FILE, ZIP_ARTIFACTS
except ImportError:  # run as tests.post_build from the project root
    from tests.pre_build import VARIANTS_FILE, ZIP_ARTIFACTS


TESTS_DIR_PATH = os.path.abspath(os.path.dirname(__file__))
ROOT_DIR = os.path.dirname(TESTS_DIR_PATH)


class PostBuildTest(unittest.TestCase):
    """
    PostBuildTest TestCase Class
    """

    def test_zip_artifacts_exist(self) -> None:
        """
        Test that all the artifacts have been created
        """
        for artifact in ZIP_ARTIFACTS:
            artifact_path = os.path.join(ROOT_DIR, artifact["name"])
            self.assertIs(
                os.path.exists(artifact_path),
                True,
                msg=f"The '{artifact_path}' doesn't exist",
            )

    def test_variant_values(self) -> None:
        """
        Test that the language variant ZIPs contain their fixed INI values
        """
        with open(VARIANTS_FILE, encoding="utf-8") as file:
            variants = json.load(file)["variants"]
        for artifact in ZIP_ARTIFACTS:
            if not artifact.get("variant"):
                continue
            with zipfile.ZipFile(os.path.join(ROOT_DIR, artifact["name"])) as zip_file:
                for path, sections in variants[artifact["variant"]]["ini"].items():
                    data = zip_file.read(path)
                    for values in sections.values():
                        for key, value in values.items():
                            self.assertIn(f"\r\n{key}={value}\r\n".encode(), data, msg=f"{artifact['name']}: {path}")


if __name__ == "__main__":
    unittest.main()

import pathlib
import sys
import unittest

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))

import prepare_flathub


ROOT = pathlib.Path(__file__).resolve().parent.parent
APP_ID = "app.musicjester.MusicJester"


class PrepareFlathubTest(unittest.TestCase):
    def test_git_source_keeps_flatpak_paths(self):
        manifest = (ROOT / "flatpak" / f"{APP_ID}.yml").read_text()
        result = prepare_flathub.apply_git_source(
            manifest, "v1.2.3", "abc123"
        )
        self.assertIn(
            "url: https://github.com/CrazyLazy79/musicjester.git", result
        )
        self.assertIn("tag: v1.2.3", result)
        self.assertIn("commit: abc123", result)
        self.assertNotIn("path: ..", result)
        self.assertIn(f"flatpak/{APP_ID}.metainfo.xml", result)
        self.assertIn(f"flatpak/{APP_ID}.desktop", result)
        lines = result.splitlines()
        sed_line = next(line for line in lines if "sed -i" in line)
        self.assertIn(f"flatpak/{APP_ID}.metainfo.xml", sed_line)
        install_line = next(
            line
            for line in lines
            if "install -Dm644" in line and ".desktop" in line
        )
        self.assertIn(f"flatpak/{APP_ID}.desktop", install_line)


if __name__ == "__main__":
    unittest.main()

import pathlib
import sys
import tempfile
import unittest
from unittest import mock

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))

import update_flatpak_sources


class UpdateFlatpakSourcesTest(unittest.TestCase):
    def test_plugin_dir_uses_the_locked_version(self):
        with tempfile.TemporaryDirectory() as tmp:
            cache = pathlib.Path(tmp)
            locked = cache / "hosted" / "pub.dev" / "audiotags-1.2.3"
            newer = cache / "hosted" / "pub.dev" / "audiotags-9.9.9"
            locked.mkdir(parents=True)
            newer.mkdir(parents=True)
            lock = {"audiotags": {"version": "1.2.3"}}
            with mock.patch.object(
                update_flatpak_sources, "lock_packages", return_value=lock
            ), mock.patch.object(
                update_flatpak_sources, "pub_cache", return_value=cache
            ):
                self.assertEqual(
                    update_flatpak_sources.plugin_dir("audiotags"), locked
                )

    def test_plugin_dir_fails_when_locked_version_is_missing(self):
        with tempfile.TemporaryDirectory() as tmp:
            cache = pathlib.Path(tmp)
            newer = cache / "hosted" / "pub.dev" / "audiotags-9.9.9"
            newer.mkdir(parents=True)
            lock = {"audiotags": {"version": "1.2.3"}}
            with mock.patch.object(
                update_flatpak_sources, "lock_packages", return_value=lock
            ), mock.patch.object(
                update_flatpak_sources, "pub_cache", return_value=cache
            ):
                with self.assertRaises(SystemExit) as error:
                    update_flatpak_sources.plugin_dir("audiotags")
                self.assertIn("audiotags 1.2.3", str(error.exception))


if __name__ == "__main__":
    unittest.main()

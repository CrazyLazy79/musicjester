#!/usr/bin/env python3
"""Builds a ready-to-submit Flathub folder from this repository.

Run:

    python3 tool/prepare_flathub.py

It writes dist/flathub/ with:
- app.musicjester.MusicJester.yml: the manifest, with the app source changed
  from a local folder to a pinned git tag of this repository
- app.musicjester.MusicJester.metainfo.xml and the desktop file
- flutter-sdk-<version>.json, pubspec-sources.json, patches/ and shared-modules/
  (Flatpak needs these files next to the manifest in the Flathub repo)
- flathub.json, which limits the app to x86_64 because the prebuilt audiotags
  library is x86_64 only

Then copy that folder into a branch of your flathub/flathub fork and open a
pull request. Update the tag by running this script again for each release.
"""

import pathlib
import re
import shutil
import subprocess
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
FLATPAK = ROOT / "flatpak"
APP_ID = "app.musicjester.MusicJester"
REPO_URL = "https://github.com/CrazyLazy79/musicjester.git"


def git(*args):
    return subprocess.check_output(["git", "-C", str(ROOT), *args], text=True).strip()


def apply_git_source(manifest, tag, commit):
    """Replaces the local folder source with a pinned git source.

    Build commands keep their flatpak/ paths: the git source is the
    repository root, and the metadata files stay in its flatpak/ folder.
    """
    source_pattern = re.compile(
        r"      - type: dir\n        path: \.\.\n        skip:\n(?:          - [^\n]+\n)+",
        re.M,
    )
    git_source = (
        "      - type: git\n"
        f"        url: {REPO_URL}\n"
        f"        tag: {tag}\n"
        f"        commit: {commit}\n"
    )
    manifest, count = source_pattern.subn(git_source, manifest, count=1)
    if count != 1:
        raise ValueError("Could not find the folder source in the Flatpak manifest")
    return manifest


def main():
    version = re.search(
        r"^version:\s*([^+\s]+)", (ROOT / "pubspec.yaml").read_text(), re.M
    ).group(1)
    tag = f"v{version}"
    try:
        commit = git("rev-parse", f"{tag}^{{commit}}")
    except subprocess.CalledProcessError:
        raise SystemExit(f"Git tag {tag} not found. Tag the release first.")

    out = ROOT / "dist" / "flathub"
    if out.exists():
        shutil.rmtree(out)
    out.mkdir(parents=True)

    manifest = (FLATPAK / f"{APP_ID}.yml").read_text()
    try:
        manifest = apply_git_source(manifest, tag, commit)
    except ValueError as error:
        raise SystemExit(str(error))
    (out / f"{APP_ID}.yml").write_text(manifest)

    for name in (f"{APP_ID}.metainfo.xml", f"{APP_ID}.desktop"):
        shutil.copy2(FLATPAK / name, out / name)
    for pattern in ("flutter-sdk-*.json", "pubspec-sources.json"):
        for path in FLATPAK.glob(pattern):
            shutil.copy2(path, out / path.name)
    shutil.copytree(FLATPAK / "patches", out / "patches")
    shutil.copytree(FLATPAK / "shared-modules", out / "shared-modules")
    if (FLATPAK / "flathub.json").is_file():
        shutil.copy2(FLATPAK / "flathub.json", out / "flathub.json")

    try:
        import yaml

        yaml.safe_load((out / f"{APP_ID}.yml").read_text())
    except ImportError:
        pass

    print(f"Flathub folder ready: {out.relative_to(ROOT)}")
    print(f"App source: {REPO_URL} tag {tag} ({commit[:12]})")
    print("Files:")
    for path in sorted(out.rglob("*")):
        if path.is_file():
            print(f"  {path.relative_to(out)}")
    print()
    print("Next steps:")
    print("1. Fork https://github.com/flathub/flathub on GitHub.")
    print(f"2. Create a branch, copy all files from {out.relative_to(ROOT)} to the branch root.")
    print("3. Open a pull request titled:")
    print(f"   Add {APP_ID}")
    print("4. Answer the review bot questions (why the permissions are needed).")


if __name__ == "__main__":
    sys.exit(main())

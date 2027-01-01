#!/usr/bin/env python3
"""Update README.md and INSTALL.md for the release that was just published.

The release workflow runs this script on main after it publishes or repairs
the release. It updates release links, asset names, Android version text and
the SHA-256 values in INSTALL.md.
"""

import os
import pathlib
import re
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
REPO = "https://github.com/CrazyLazy79/musicjester"


def update_text(text, version, build, tag, hashes):
    # Tag links such as [v2.0.18-jester11](.../releases/tag/v2.0.18-jester11).
    text = re.sub(
        rf"\[v[0-9][^\]]*\]\({re.escape(REPO)}/releases/tag/[^)\s]+\)",
        f"[v{version}]({REPO}/releases/tag/{tag})",
        text,
    )
    text = re.sub(
        rf"\({re.escape(REPO)}/releases/tag/[^)\s]+\)",
        f"({REPO}/releases/tag/{tag})",
        text,
    )

    # Direct download links.
    text = re.sub(
        rf"({re.escape(REPO)}/releases/download/)[^/\s)]+/",
        rf"\g<1>{tag}/",
        text,
    )

    # Asset file names used in links, code blocks and commands.
    asset_patterns = [
        (
            r"music-jester-v[0-9][0-9A-Za-z.+-]*-arm64-v8a\.apk",
            f"music-jester-v{version}-arm64-v8a.apk",
        ),
        (
            r"music-jester_[0-9][0-9A-Za-z.+-]*_amd64\.deb",
            f"music-jester_{version}_amd64.deb",
        ),
        (
            r"music-jester-v[0-9][0-9A-Za-z.+-]*-x86_64\.flatpak",
            f"music-jester-v{version}-x86_64.flatpak",
        ),
        (
            r"music-jester-v[0-9][0-9A-Za-z.+-]*-windows-x64-setup\.exe",
            f"music-jester-v{version}-windows-x64-setup.exe",
        ),
        (
            r"music-jester-v[0-9][0-9A-Za-z.+-]*-windows-x64\.zip",
            f"music-jester-v{version}-windows-x64.zip",
        ),
        (
            r"music-jester-source-[0-9][0-9A-Za-z.+-]*\.tar\.gz",
            f"music-jester-source-{version}.tar.gz",
        ),
    ]
    for pattern, replacement in asset_patterns:
        text = re.sub(pattern, replacement, text)

    # Android version and build number in INSTALL.md.
    text = re.sub(
        r"(- Version:\s*`)[^`\n]+`(\s*\(`)[^`\n]+`(\))",
        rf"\g<1>{version}`\g<2>{build}`\g<3>",
        text,
    )

    # SHA-256 values in INSTALL.md.
    hash_patterns = [
        (r"(Debian package SHA-256:\s*`)[^`\n]+`", hashes["DEB_SHA"]),
        (r"(APK SHA-256:\s*`)[^`\n]+`", hashes["APK_SHA"]),
        (r"(Windows ZIP SHA-256:\s*`)[^`\n]+`", hashes["WIN_SHA"]),
        (r"(Windows installer SHA-256:\s*`)[^`\n]+`", hashes["WIN_SETUP_SHA"]),
        (r"(Flatpak SHA-256:\s*`)[^`\n]+`", hashes["FLATPAK_SHA"]),
    ]
    for pattern, digest in hash_patterns:
        text = re.sub(pattern, lambda match, value=digest: match.group(1) + value + "`", text)
    return text


def main():
    pubspec = (ROOT / "pubspec.yaml").read_text()
    match = re.search(r"^version:\s*([^+\s]+)(?:\+(\d+))?", pubspec, re.M)
    if not match:
        raise SystemExit("Could not read the version from pubspec.yaml")
    version = match.group(1)
    build = match.group(2) or "0"
    tag = os.environ.get("GITHUB_REF_NAME") or f"v{version}"
    if tag != f"v{version}":
        raise SystemExit(f"Tag {tag} does not match pubspec version {version}.")

    hashes = {}
    for key in ("DEB_SHA", "APK_SHA", "WIN_SHA", "WIN_SETUP_SHA", "FLATPAK_SHA"):
        value = os.environ.get(key, "")
        if not re.fullmatch(r"[0-9a-f]{64}", value):
            raise SystemExit(f"Missing or invalid {key} in the environment.")
        hashes[key] = value

    changed = []
    for name in ("README.md", "INSTALL.md"):
        path = ROOT / name
        old = path.read_text()
        new = update_text(old, version, build, tag, hashes)
        if new != old:
            path.write_text(new)
            changed.append(name)

    if changed:
        print("Updated: " + ", ".join(changed))
    else:
        print("README.md and INSTALL.md are up to date.")
    return 0


if __name__ == "__main__":
    sys.exit(main())

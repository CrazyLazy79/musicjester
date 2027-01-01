#!/usr/bin/env python3
"""Regenerate Flatpak dependency files after a dependency update.

Run this after you change pubspec.yaml, add a new Flutter tool dependency, or
upgrade a plugin that downloads a prebuilt library:

    python3 tool/update_flatpak_sources.py

The script does two things:
1. Rewrites flatpak/pubspec-sources.json from pubspec.lock and the Flutter
   SDK flutter_tools/pubspec.lock.
2. Reads the mimalloc and audiotags download URLs from the pinned plugins in
   the pub cache, downloads the archives and updates their URL, SHA-256 and
   file name in flatpak/app.musicjester.MusicJester.yml.

Needs PyYAML. For hosted packages whose downloaded hash is not in the pub
cache, the script downloads the package archive to compute the hash.

Options:
  --check   Do not write files. Exit 1 if any file is out of date.
"""

import hashlib
import json
import os
import pathlib
import re
import shutil
import sys
import tempfile
import urllib.request

import yaml

ROOT = pathlib.Path(__file__).resolve().parent.parent
LOCK = ROOT / "pubspec.lock"
SOURCES_OUT = ROOT / "flatpak" / "pubspec-sources.json"
MANIFEST = ROOT / "flatpak" / "app.musicjester.MusicJester.yml"


def flutter_root():
    env = os.environ.get("FLUTTER_ROOT")
    if env:
        return pathlib.Path(env)
    binary = os.environ.get("FLUTTER_BIN") or shutil.which("flutter")
    if not binary:
        raise SystemExit(
            "Flutter not found. Set FLUTTER_ROOT or put flutter on PATH."
        )
    return pathlib.Path(os.path.realpath(binary)).parent.parent


def pub_cache():
    if os.environ.get("PUB_CACHE"):
        return pathlib.Path(os.environ["PUB_CACHE"])
    if os.name == "nt" and os.environ.get("LOCALAPPDATA"):
        cache = pathlib.Path(os.environ["LOCALAPPDATA"]) / "Pub" / "Cache"
        if cache.is_dir():
            return cache
    return pathlib.Path.home() / ".pub-cache"


def lock_packages(path):
    data = yaml.safe_load(path.read_text()) or {}
    packages = data.get("packages") or {}
    return {name: info for name, info in packages.items() if isinstance(info, dict)}


def fetch(url, cache):
    name = hashlib.sha256(url.encode()).hexdigest()[:16]
    cached = cache / name
    if not cached.is_file():
        request = urllib.request.Request(url, headers={"User-Agent": "music-jester"})
        with urllib.request.urlopen(request, timeout=120) as response:
            cached.write_bytes(response.read())
    return cached.read_bytes()


def hosted_sha(name, version, info, cache):
    desc = info.get("description")
    if isinstance(desc, dict):
        if desc.get("sha256"):
            return desc["sha256"]
        url = desc.get("url", "https://pub.dev")
    else:
        url = str(desc)
    host = re.sub(r"^https?://", "", url).split("/")[0]
    hash_file = pub_cache() / "hosted-hashes" / host / f"{name}-{version}.sha256"
    if hash_file.is_file():
        return hash_file.read_text().strip()
    data = fetch(f"https://{host}/api/archives/{name}-{version}.tar.gz", cache)
    return hashlib.sha256(data).hexdigest()


def append_package(out, name, info, cache):
    version = info["version"]
    source = info.get("source")
    if source == "hosted":
        desc = info.get("description")
        url = desc.get("url", "https://pub.dev") if isinstance(desc, dict) else str(desc)
        host = re.sub(r"^https?://", "", url).split("/")[0]
        sha = hosted_sha(name, version, info, cache)
        out.append(
            {
                "type": "archive",
                "archive-type": "tar-gzip",
                "url": f"https://{host}/api/archives/{name}-{version}.tar.gz",
                "sha256": sha,
                "strip-components": 0,
                "dest": f".pub-cache/hosted/{host}/{name}-{version}",
            }
        )
        out.append(
            {
                "type": "inline",
                "contents": sha,
                "dest": f".pub-cache/hosted-hashes/{host}",
                "dest-filename": f"{name}-{version}.sha256",
            }
        )
    elif source == "git":
        desc = info["description"]
        url = desc["url"]
        git_url = url if url.endswith(".git") else url + ".git"
        commit = desc["resolved-ref"]
        cache_dir = hashlib.sha1(git_url.encode()).hexdigest()
        dest = f".pub-cache/git/{name}-{commit}"
        out.append(
            {
                "type": "git",
                "url": git_url,
                "commit": commit,
                "dest": dest,
            }
        )
        out.append(
            {
                "type": "shell",
                "commands": [
                    f"mkdir -p .pub-cache/git/cache/{name}-{cache_dir}",
                    f"cp -rf {dest}/.git/* .pub-cache/git/cache/{name}-{cache_dir}/",
                ],
            }
        )
    elif source in ("path", "sdk"):
        # Path and Flutter SDK packages come from the Flutter SDK module.
        return
    else:
        raise SystemExit(f"Unknown package source {source!r} for {name}")


def build_sources(cache):
    app = lock_packages(LOCK)
    tool_lock = flutter_root() / "packages" / "flutter_tools" / "pubspec.lock"
    if not tool_lock.is_file():
        raise SystemExit(f"Flutter tool lock file not found: {tool_lock}")
    tool = lock_packages(tool_lock)
    combined = []
    seen = set()
    for packages in (app, tool):
        for name, info in packages.items():
            key = (name, info["version"])
            if key in seen:
                continue
            seen.add(key)
            combined.append((name, info))
    out = []
    for name, info in sorted(combined, key=lambda item: item[0]):
        append_package(out, name, info, cache)
    return out


def plugin_dir(name):
    """Return the cached plugin directory for the locked [name] version."""
    info = lock_packages(LOCK).get(name)
    if not info or "version" not in info:
        raise SystemExit(f"Package {name} is not in pubspec.lock")
    version = info["version"]
    locked = pub_cache() / "hosted" / "pub.dev" / f"{name}-{version}"
    if locked.is_dir():
        return locked
    raise SystemExit(
        f"Locked plugin not found in pub cache: {name} {version}. "
        "Run flutter pub get first."
    )


def sync_manifest(cache):
    text = MANIFEST.read_text()
    new = text

    # mimalloc: settings live in media_kit_libs_linux's Linux CMakeLists.txt.
    media_kit = plugin_dir("media_kit_libs_linux")
    cmake = (media_kit / "linux" / "CMakeLists.txt").read_text()
    m_url = re.search(r'set\(MIMALLOC_URL "([^"]+)"\)', cmake)
    m_file = re.search(r'set\(MIMALLOC "([^"]+)"\)', cmake)
    if not m_url or not m_file:
        raise SystemExit(f"Could not read mimalloc settings from {media_kit}")
    m_sha = hashlib.sha256(fetch(m_url.group(1), cache)).hexdigest()
    new, count = re.subn(
        r"(# media_kit_libs_linux[\s\S]*?- type: file\n        url: )\S+"
        r"(\n        sha256: )[0-9a-f]+"
        r"(\n        dest: build/linux/x64/release\n        dest-filename: )[^\n]+",
        lambda m: m.group(1)
        + m_url.group(1)
        + m.group(2)
        + m_sha
        + m.group(3)
        + m_file.group(1),
        new,
        count=1,
    )
    if count != 1:
        raise SystemExit("Could not find the mimalloc source in the manifest")

    # audiotags: version is in the plugin's Linux CMakeLists.txt.
    audiotags = plugin_dir("audiotags")
    cmake = (audiotags / "linux" / "CMakeLists.txt").read_text()
    version = re.search(r'set\(Version "([^"]+)"\)', cmake)
    if not version:
        raise SystemExit(f"Could not read audiotags version from {audiotags}")
    a_url = (
        "https://github.com/erikas-taroza/audiotags/releases/download/"
        f"v{version.group(1)}/linux.tar.gz"
    )
    a_sha = hashlib.sha256(fetch(a_url, cache)).hexdigest()
    new, count = re.subn(
        r"(# audiotags downloads[\s\S]*?- type: file\n        url: )\S+"
        r"(\n        sha256: )[0-9a-f]+",
        lambda m: m.group(1) + a_url + m.group(2) + a_sha,
        new,
        count=1,
    )
    if count != 1:
        raise SystemExit("Could not find the audiotags source in the manifest")
    return new


def main():
    check = "--check" in sys.argv[1:]
    changed = []

    with tempfile.TemporaryDirectory() as tmp:
        cache = pathlib.Path(tmp)
        sources = build_sources(cache)
        manifest = sync_manifest(cache)

    text = json.dumps(sources, indent=2) + "\n"
    old = SOURCES_OUT.read_text() if SOURCES_OUT.is_file() else None
    if old != text:
        changed.append(str(SOURCES_OUT.relative_to(ROOT)))
        if not check:
            SOURCES_OUT.write_text(text)

    old = MANIFEST.read_text()
    if old != manifest:
        changed.append(str(MANIFEST.relative_to(ROOT)))
        if not check:
            MANIFEST.write_text(manifest)

    if check and changed:
        print("Out of date: " + ", ".join(changed))
        print("Run: python3 tool/update_flatpak_sources.py")
        return 1
    if changed:
        print("Updated: " + ", ".join(changed))
    else:
        print("Flatpak sources and pins are up to date.")
    return 0


if __name__ == "__main__":
    sys.exit(main())

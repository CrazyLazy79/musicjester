#!/usr/bin/env bash
set -euo pipefail

source "$(dirname "$0")/find_pub_cache.sh"

python3 - "$PUB" <<'PY'
import glob
import pathlib
import sys

pub = pathlib.Path(sys.argv[1])


def patch(path, pairs, add_kotlin_plugin=False):
    p = pathlib.Path(path)
    if not p.exists():
        raise SystemExit(f"patch target missing: {p}")
    text = p.read_text()
    original = text
    for old, new in pairs:
        if old in text:
            text = text.replace(old, new)
    if add_kotlin_plugin and 'id("org.jetbrains.kotlin.android")' not in text:
        text = text.replace(
            'plugins {\n    id("com.android.library")',
            'plugins {\n    id("com.android.library")\n    id("org.jetbrains.kotlin.android")',
        )
    # Fail the build if a plugin changed and the patch no longer applies.
    missing = [new for _, new in pairs if new not in text]
    if add_kotlin_plugin and 'id("org.jetbrains.kotlin.android")' not in text:
        missing.append('id("org.jetbrains.kotlin.android")')
    if missing:
        raise SystemExit(
            f"patch failed: {p}\n  new text not found: {missing[0][:100]!r}"
        )
    if text != original:
        p.write_text(text)
        print(f"patched: {p}")
    else:
        print(f"already ok: {p}")


patch(
    pub / "hosted/pub.dev/file_picker-11.0.3/android/build.gradle",
    [
        ("kotlin_version = '1.8.22'", "kotlin_version = '2.2.20'"),
        ("com.android.tools.build:gradle:8.5.1", "com.android.tools.build:gradle:9.1.1"),
        (
            "if (!isAgp9OrAbove) {\n    apply plugin: 'org.jetbrains.kotlin.android'\n}",
            "apply plugin: 'org.jetbrains.kotlin.android'",
        ),
        (
            "if (!isAgp9OrAbove) {\n        kotlinOptions {\n            jvmTarget = JavaVersion.VERSION_17.toString()\n        }\n    }",
            "kotlinOptions {\n        jvmTarget = JavaVersion.VERSION_17.toString()\n    }",
        ),
    ],
)

patch(
    pub / "hosted/pub.dev/audio_session-0.2.4/android/build.gradle.kts",
    [
        ('val agpVersion = "9.0.1"', 'val agpVersion = "9.1.1"'),
        (
            'if (agpMajor < 9) {\n   apply(plugin = "org.jetbrains.kotlin.android")\n}',
            'apply(plugin = "org.jetbrains.kotlin.android")',
        ),
    ],
)

patch(
    pub / "hosted/pub.dev/audiotags-1.4.5/android/build.gradle",
    [
        ("ext.kotlin_version = '1.6.10'", "ext.kotlin_version = '2.2.20'"),
        ("com.android.tools.build:gradle:7.1.2", "com.android.tools.build:gradle:9.1.1"),
        ("compileSdkVersion 31", "compileSdkVersion 36"),
        ("minSdkVersion 21", "minSdkVersion 24"),
        ("sourceCompatibility JavaVersion.VERSION_1_8", "sourceCompatibility JavaVersion.VERSION_17"),
        ("targetCompatibility JavaVersion.VERSION_1_8", "targetCompatibility JavaVersion.VERSION_17"),
        ("jvmTarget = '1.8'", "jvmTarget = '17'"),
    ],
)

def glob_targets(pattern):
    paths = sorted(glob.glob(str(pub / pattern)))
    if not paths:
        raise SystemExit(f"patch target missing: {pub / pattern}")
    return paths


for path in glob_targets("git/receive_sharing_intent-*/android/build.gradle"):
    patch(
        path,
        [
            ("ext.kotlin_version = '1.9.22'", "ext.kotlin_version = '2.2.20'"),
            ("com.android.tools.build:gradle:7.3.1", "com.android.tools.build:gradle:9.1.1"),
            ("compileSdk 34", "compileSdk 36"),
            ("minSdkVersion 19", "minSdkVersion 24"),
            (
                "    kotlinOptions {\n        jvmTarget = '1.8' // Or JavaVersion.VERSION_1_8\n    }",
                "    compileOptions {\n        sourceCompatibility JavaVersion.VERSION_17\n        targetCompatibility JavaVersion.VERSION_17\n    }\n    kotlinOptions {\n        jvmTarget = '17'\n    }",
            ),
        ],
    )

patch(
    pub / "hosted/pub.dev/dynamic_color-1.9.0/android/build.gradle.kts",
    [("com.android.tools.build:gradle:8.13.1", "com.android.tools.build:gradle:9.1.1")],
    add_kotlin_plugin=True,
)

# The local YouTube stream server can take longer than 5 seconds to resolve
# the first request. Give mpv more time before it gives up.
for path in glob_targets(
    "hosted/pub.dev/media_kit-*/lib/src/player/native/player/real.dart"
):
    patch(path, [("'network-timeout': '5'", "'network-timeout': '30'")])

# just_audio_media_kit adds each queue item and moves it with an index that is
# one past the end. mpv rejects every move and fills the log with errors. Add
# all new items first, then move them only when inserting before the end.
for path in glob_targets(
    "hosted/pub.dev/just_audio_media_kit-*/lib/mediakit_player.dart"
):
    patch(
        path,
        [
            (
                """    // _logger.fine('concatenatingInsertAll(${request.toMap()})');
    for (final source in request.children) {
      await _player.add(_convertAudioSourceIntoMediaKit(source));

      final length = _player.state.playlist.medias.length;

      if (length == 0 || length == 1) continue;

      if (request.index < (length - 1) && request.index >= 0) {
        await _player.move(length, request.index);
      }
    }

    return ConcatenatingInsertAllResponse();""",
                """    // _logger.fine('concatenatingInsertAll(${request.toMap()})');
    final startLength = _player.state.playlist.medias.length;
    for (final source in request.children) {
      await _player.add(_convertAudioSourceIntoMediaKit(source));
    }

    // Move each new item once into place only when inserting before the end.
    if (request.index >= 0 && request.index < startLength) {
      for (var i = 0; i < request.children.length; i++) {
        await _player.move(startLength + i, request.index + i);
      }
    }

    return ConcatenatingInsertAllResponse();""",
            )
        ],
    )
PY

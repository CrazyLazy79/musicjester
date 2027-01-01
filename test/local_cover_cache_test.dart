import 'dart:io';
import 'dart:typed_data';

import 'package:audiotags/audiotags.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gyawun/utils/local_cover_cache.dart';

void main() {
  late Directory tempDir;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('mj-cover-cache-test');
    LocalCoverCache.clear();
    LocalCoverCache.debugTagReader = null;
  });

  tearDown(() async {
    LocalCoverCache.clear();
    LocalCoverCache.debugTagReader = null;
    if (await tempDir.exists()) await tempDir.delete(recursive: true);
  });

  Future<Tag> tagWith(List<int> bytes) async => Tag(
    pictures: [
      Picture(
        bytes: Uint8List.fromList(bytes),
        pictureType: PictureType.coverFront,
      ),
    ],
  );

  test('caches cover art until the file changes', () async {
    final file = File('${tempDir.path}/song.m4a');
    await file.writeAsBytes([1, 2, 3]);
    var reads = 0;
    Future<Tag?> reader(String path) async {
      reads++;
      return tagWith(reads == 1 ? [1] : [2, 3]);
    }

    final first = await LocalCoverCache.imageForPath(
      file.path,
      tagReader: reader,
    );
    expect(first, isNotNull);
    expect(first!.bytes, [1]);
    expect(reads, 1);

    final second = await LocalCoverCache.imageForPath(
      file.path,
      tagReader: reader,
    );
    expect(identical(second, first), isTrue);
    expect(reads, 1);

    await file.writeAsBytes([1, 2, 3, 4]);
    final third = await LocalCoverCache.imageForPath(
      file.path,
      tagReader: reader,
    );
    expect(third, isNotNull);
    expect(third!.bytes, [2, 3]);
    expect(reads, 2);
  });

  test('drops the cached cover after remove or file deletion', () async {
    final file = File('${tempDir.path}/song.m4a');
    await file.writeAsBytes([1, 2, 3]);
    var reads = 0;
    Future<Tag?> reader(String path) async {
      reads++;
      return tagWith([reads]);
    }

    await LocalCoverCache.imageForPath(file.path, tagReader: reader);
    LocalCoverCache.remove(file.path);
    await LocalCoverCache.imageForPath(file.path, tagReader: reader);
    expect(reads, 2);

    await file.delete();
    final missing = await LocalCoverCache.imageForPath(
      file.path,
      tagReader: reader,
    );
    expect(missing, isNull);
    expect(reads, 2);
  });
}

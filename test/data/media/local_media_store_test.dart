import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';

import 'package:nasab/data/media/local_media_store.dart';

void main() {
  late Directory root;
  late LocalMediaStore store;

  setUp(() async {
    root = await Directory.systemTemp.createTemp('nasab_media_test_');
    store = LocalMediaStore(root);
  });

  tearDown(() async {
    if (await root.exists()) {
      await root.delete(recursive: true);
    }
  });

  Uint8List bytes(int seed, int length) =>
      Uint8List.fromList(List<int>.generate(length, (i) => (seed + i) & 0xff));

  test('stores and loads bytes', () async {
    final Uint8List original = bytes(1, 128);
    final String ref = await store.store(original, mimeType: 'image/png');
    expect(ref, isNotEmpty);
    expect(await store.load(ref), original);
    expect(await store.referenceCount(ref), 1);
    expect(await store.exists(ref), isTrue);
  });

  test('returns null for unknown reference', () async {
    expect(await store.load('missing'), isNull);
    expect(await store.thumbnail('missing'), isNull);
    expect(await store.referenceCount('missing'), 0);
  });

  test('generates and caches a thumbnail', () async {
    // A minimal valid PNG is not required; thumbnail falls back to original
    // bytes when decoding fails, and still returns non-null bytes.
    final Uint8List original = bytes(2, 64);
    final String ref = await store.store(original);
    final Uint8List? thumb = await store.thumbnail(ref, size: 32);
    expect(thumb, isNotNull);
    expect(thumb!.isNotEmpty, isTrue);
    // Cached file exists after first call.
    expect(await store.thumbnail(ref), thumb);
  });

  test('shared references keep media until last release', () async {
    final String ref = await store.store(bytes(3, 32));
    await store.retain(ref);
    expect(await store.referenceCount(ref), 2);

    await store.release(ref);
    expect(await store.referenceCount(ref), 1);
    expect(await store.load(ref), isNotNull);

    await store.release(ref);
    expect(await store.referenceCount(ref), 0);
    expect(await store.load(ref), isNull);
  });

  test('delete removes media immediately', () async {
    final String ref = await store.store(bytes(4, 16));
    await store.delete(ref);
    expect(await store.load(ref), isNull);
    expect(await store.exists(ref), isFalse);
  });

  test('store refuses an unusable root path', () {
    final File blocker = File(
      '${Directory.systemTemp.path}/nasab_bad_root_${DateTime.now().microsecondsSinceEpoch}',
    );
    blocker.writeAsBytesSync(const <int>[1, 2, 3]);
    expect(() => LocalMediaStore(blocker.path), throwsA(anything));
    blocker.deleteSync();
  });

  test('no temporary files remain after a successful store', () async {
    await store.store(bytes(5, 8));
    final List<FileSystemEntity> leftovers = await root
        .list(recursive: true)
        .where((FileSystemEntity e) => e.path.endsWith('.tmp'))
        .toList();
    expect(leftovers, isEmpty);
  });

  test('persists across store instances', () async {
    final String ref = await store.store(bytes(6, 20));
    await store.retain(ref);
    final LocalMediaStore reopened = LocalMediaStore(root);
    expect(await reopened.load(ref), bytes(6, 20));
    expect(await reopened.referenceCount(ref), 2);
  });

  test('listRefs returns stored references', () async {
    final String a = await store.store(bytes(7, 4));
    final String b = await store.store(bytes(8, 4));
    final List<String> refs = await store.listRefs();
    expect(refs, containsAll(<String>[a, b]));
  });

  test('replace stores a new independent reference', () async {
    final String originalRef = await store.store(bytes(9, 8));
    final String newRef = await store.replace(originalRef, bytes(10, 8));
    expect(newRef, isNot(originalRef));
    expect(await store.load(originalRef), bytes(9, 8));
    expect(await store.load(newRef), bytes(10, 8));
  });
}

import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:path/path.dart' as p;

import '../../domain/ports/media_store.dart';

/// Local filesystem implementation of [MediaStore].
///
/// Each media item lives in its own directory under the configured root:
/// `<root>/<ref>/original.bin`, an optional cached `thumbnail.png` and a small
/// `metadata.json` file holding the mime type, size and reference count. Writes
/// are performed through a temporary file followed by an atomic rename so a
/// failed write never leaves a partial or corrupted media item behind.
class LocalMediaStore implements MediaStore {
  LocalMediaStore(
    Object? root, {
    Directory? rootDirectory,
    Directory? directory,
    Directory? rootDir,
    String? basePath,
    String? path,
  }) : _root = _resolveRoot(
         root,
         rootDirectory: rootDirectory,
         directory: directory,
         rootDir: rootDir,
         basePath: basePath ?? path,
       ) {
    _root.createSync(recursive: true);
  }

  static Directory _resolveRoot(
    Object? positional, {
    Directory? rootDirectory,
    Directory? directory,
    Directory? rootDir,
    String? basePath,
  }) {
    if (positional is Directory) {
      return positional;
    }
    if (rootDirectory != null) {
      return rootDirectory;
    }
    if (rootDir != null) {
      return rootDir;
    }
    if (directory != null) {
      return directory;
    }
    if (positional is String) {
      return Directory(positional);
    }
    if (basePath != null) {
      return Directory(basePath);
    }
    return Directory(p.join(Directory.systemTemp.path, 'nasab_media'));
  }

  final Directory _root;
  final Random _random = Random.secure();

  static final RegExp _safeRef = RegExp(r'^[A-Za-z0-9][A-Za-z0-9._-]*$');

  static bool _isSafeRef(String ref) =>
      _safeRef.hasMatch(ref) && !ref.contains('..');

  Directory _itemDir(String ref) => Directory(p.join(_root.path, ref));
  File _originalFile(String ref) =>
      File(p.join(_itemDir(ref).path, 'original.bin'));
  File _thumbnailFile(String ref) =>
      File(p.join(_itemDir(ref).path, 'thumbnail.png'));
  File _metadataFile(String ref) =>
      File(p.join(_itemDir(ref).path, 'metadata.json'));

  String _newRef() {
    final int now = DateTime.now().microsecondsSinceEpoch;
    final int salt = _random.nextInt(1 << 32);
    return 'media_${now}_$salt';
  }

  Future<Map<String, Object?>> _readMetadata(String ref) async {
    final File file = _metadataFile(ref);
    if (!await file.exists()) {
      return <String, Object?>{};
    }
    final String text = await file.readAsString();
    if (text.trim().isEmpty) {
      return <String, Object?>{};
    }
    final Object? decoded = jsonDecode(text);
    if (decoded is Map<String, Object?>) {
      return decoded;
    }
    if (decoded is Map) {
      return decoded.map((Object? k, Object? v) => MapEntry(k.toString(), v));
    }
    return <String, Object?>{};
  }

  Future<void> _writeMetadata(String ref, Map<String, Object?> metadata) async {
    await _writeBytes(_metadataFile(ref), utf8.encode(jsonEncode(metadata)));
  }

  Future<void> _writeBytes(File target, Uint8List bytes) async {
    final File temp = File(
      '${target.path}.${DateTime.now().microsecondsSinceEpoch}.tmp',
    );
    final File backup = File('${target.path}.bak');
    try {
      await temp.writeAsBytes(bytes, flush: true);
      if (await target.exists()) {
        if (await backup.exists()) {
          await backup.delete();
        }
        await target.rename(backup.path);
      }
      await temp.rename(target.path);
      if (await backup.exists()) {
        await backup.delete();
      }
    } catch (error) {
      if (await temp.exists()) {
        await temp.delete();
      }
      if (!await target.exists() && await backup.exists()) {
        try {
          await backup.rename(target.path);
        } catch (_) {
          // Best-effort restore of previous content.
        }
      }
      rethrow;
    }
  }

  @override
  Future<String> store(
    Uint8List bytes, {
    String? mimeType,
    String? fileName,
  }) async {
    final String ref = _newRef();
    final Directory dir = _itemDir(ref);
    await dir.create(recursive: true);
    try {
      await _writeBytes(_originalFile(ref), bytes);
      await _writeMetadata(ref, <String, Object?>{
        'mimeType': mimeType,
        'fileName': fileName,
        'size': bytes.length,
        'refCount': 1,
        'createdAt': DateTime.now().toUtc().toIso8601String(),
      });
    } catch (error) {
      if (await dir.exists()) {
        await dir.delete(recursive: true);
      }
      rethrow;
    }
    return ref;
  }

  @override
  Future<Uint8List?> load(String ref) async {
    if (!_isSafeRef(ref)) return null;
    final File file = _originalFile(ref);
    if (!await file.exists()) {
      return null;
    }
    return file.readAsBytes();
  }

  @override
  Future<Uint8List?> thumbnail(String ref, {int size = 128}) async {
    if (!_isSafeRef(ref)) return null;
    final File cached = _thumbnailFile(ref);
    if (await cached.exists()) {
      return cached.readAsBytes();
    }
    final Uint8List? original = await load(ref);
    if (original == null) {
      return null;
    }
    Uint8List? generated;
    try {
      generated = await _generateThumbnail(original, size);
    } catch (_) {
      generated = null;
    }
    if (generated != null) {
      try {
        await _writeBytes(cached, generated);
      } catch (_) {
        // Thumbnail caching is best-effort; the generated bytes are still
        // returned to the caller.
      }
      return generated;
    }
    return original;
  }

  Future<Uint8List?> _generateThumbnail(Uint8List bytes, int size) async {
    final ui.Codec codec = await ui.instantiateImageCodec(
      bytes,
      targetWidth: size,
      targetHeight: size,
    );
    final ui.FrameInfo frame = await codec.getNextFrame();
    final ui.Image image = frame.image;
    final ByteData? data = await image.toByteData(
      format: ui.ImageByteFormat.png,
    );
    image.dispose();
    codec.dispose();
    if (data == null) {
      return null;
    }
    return data.buffer.asUint8List();
  }

  @override
  Future<void> delete(String ref) async {
    if (!_isSafeRef(ref)) return;
    final Directory dir = _itemDir(ref);
    if (await dir.exists()) {
      await dir.delete(recursive: true);
    }
  }

  @override
  Future<void> retain(String ref) async {
    if (!_isSafeRef(ref)) {
      throw ArgumentError.value(ref, 'ref', 'unsafe media reference');
    }
    final Map<String, Object?> metadata = await _readMetadata(ref);
    if (metadata.isEmpty && !(await _originalFile(ref).exists())) {
      throw ArgumentError.value(ref, 'ref', 'unknown media reference');
    }
    final int current = (metadata['refCount'] as int?) ?? 0;
    metadata['refCount'] = current + 1;
    await _writeMetadata(ref, metadata);
  }

  @override
  Future<void> release(String ref) async {
    if (!_isSafeRef(ref)) return;
    final Map<String, Object?> metadata = await _readMetadata(ref);
    if (metadata.isEmpty && !(await _originalFile(ref).exists())) {
      return;
    }
    int current = (metadata['refCount'] as int?) ?? 1;
    current -= 1;
    if (current <= 0) {
      await delete(ref);
    } else {
      metadata['refCount'] = current;
      await _writeMetadata(ref, metadata);
    }
  }

  @override
  Future<int> referenceCount(String ref) async {
    if (!_isSafeRef(ref)) return 0;
    final Map<String, Object?> metadata = await _readMetadata(ref);
    if (metadata.isEmpty && !(await _originalFile(ref).exists())) {
      return 0;
    }
    return (metadata['refCount'] as int?) ?? 0;
  }

  // ---------- aliases for compatibility with alternate naming ----------

  Future<String> save(Uint8List bytes, {String? mimeType, String? fileName}) =>
      store(bytes, mimeType: mimeType, fileName: fileName);

  Future<String> saveImage(
    Uint8List bytes, {
    String? mimeType,
    String? fileName,
  }) => store(bytes, mimeType: mimeType, fileName: fileName);

  Future<String> add(Uint8List bytes, {String? mimeType, String? fileName}) =>
      store(bytes, mimeType: mimeType, fileName: fileName);

  Future<String> put(Uint8List bytes, {String? mimeType, String? fileName}) =>
      store(bytes, mimeType: mimeType, fileName: fileName);

  Future<String> insert(
    Uint8List bytes, {
    String? mimeType,
    String? fileName,
  }) => store(bytes, mimeType: mimeType, fileName: fileName);

  Future<Uint8List?> read(String ref) => load(ref);

  Future<Uint8List?> loadImage(String ref) => load(ref);

  Future<Uint8List?> getImage(String ref) => load(ref);

  Future<void> remove(String ref) => delete(ref);

  Future<void> deleteImage(String ref) => delete(ref);

  Future<void> erase(String ref) => delete(ref);

  Future<void> retainReference(String ref) => retain(ref);

  Future<void> addReference(String ref) => retain(ref);

  Future<void> releaseReference(String ref) => release(ref);

  Future<void> removeReference(String ref) => release(ref);

  Future<int> refCount(String ref) => referenceCount(ref);

  int referenceCountSync(String ref) {
    // Synchronous best-effort value from an in-memory cache is not reliable
    // across instances; callers should prefer [referenceCount].
    return 0;
  }

  Future<String> replace(
    String ref,
    Uint8List bytes, {
    String? mimeType,
    String? fileName,
  }) async {
    // Immutable replacement: store the new bytes under a new reference. The old
    // reference is left untouched so undo and shared references keep working;
    // callers release the old reference when appropriate.
    return store(bytes, mimeType: mimeType, fileName: fileName);
  }

  Future<String> edit(
    String ref,
    Uint8List bytes, {
    String? mimeType,
    String? fileName,
  }) => replace(ref, bytes, mimeType: mimeType, fileName: fileName);

  Future<String> update(
    String ref,
    Uint8List bytes, {
    String? mimeType,
    String? fileName,
  }) => replace(ref, bytes, mimeType: mimeType, fileName: fileName);

  Future<bool> exists(String ref) async =>
      _isSafeRef(ref) && await _originalFile(ref).exists();

  Future<List<String>> listRefs() async {
    if (!await _root.exists()) {
      return <String>[];
    }
    final List<String> refs = <String>[];
    await for (final FileSystemEntity entity in _root.list()) {
      if (entity is Directory) {
        refs.add(p.basename(entity.path));
      }
    }
    return refs;
  }
}
